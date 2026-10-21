import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/data/datasources/local/local_reconciliation_repository.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/reconciliation_record.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/models/reconciliation_diagnosis.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';

class ReconciliationService {
  static final ReconciliationService _instance = ReconciliationService._internal();

  final PocketService _pocketService;
  final TransactionService _txService;
  final IReconciliationRepository _repo;

  static const String _cachePrefix = 'cached_reconciliation_records_';

  factory ReconciliationService({
    PocketService? pocketService,
    TransactionService? txService,
    IReconciliationRepository? repo,
  }) {
    if (pocketService != null || txService != null || repo != null) {
      return ReconciliationService._custom(
        pocketService ?? PocketService(),
        txService ?? TransactionService(),
        repo ?? LocalReconciliationRepository(),
      );
    }
    return _instance;
  }

  ReconciliationService._internal()
      : _pocketService = PocketService(),
        _txService = TransactionService(),
        _repo = LocalReconciliationRepository();

  ReconciliationService._custom(this._pocketService, this._txService, this._repo);

  /// Diagnose balance discrepancy between user's actual bank/e-wallet balance and Peggy's recorded balance.
  ReconciliationDiagnosis diagnose({
    required Pocket pocket,
    required double actualBalance,
  }) {
    final recordedBalance = pocket.balance;
    final discrepancy = actualBalance - recordedBalance;

    final allTx = _txService.getAllTransactions();
    final pId = int.tryParse(pocket.id);
    final pocketTx = allTx.where((t) => t.pocketId == pId).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    // Detect potential duplicate transactions (same amount as discrepancy or repeated recent amounts)
    final potentialDuplicates = <Transaction>[];
    final discMag = discrepancy.abs();

    if (discMag > 0.009) {
      for (final tx in pocketTx) {
        if ((tx.amount - discMag).abs() < 0.01) {
          potentialDuplicates.add(tx);
        }
      }
    }

    // Also scan for duplicate transactions with identical title & amount within 48 hours
    for (int i = 0; i < pocketTx.length; i++) {
      for (int j = i + 1; j < pocketTx.length; j++) {
        final a = pocketTx[i];
        final b = pocketTx[j];
        if (a.amount == b.amount &&
            a.title.toLowerCase().trim() == b.title.toLowerCase().trim() &&
            a.date.difference(b.date).inHours.abs() < 48) {
          if (!potentialDuplicates.contains(a)) potentialDuplicates.add(a);
          if (!potentialDuplicates.contains(b)) potentialDuplicates.add(b);
        }
      }
    }

    return ReconciliationDiagnosis(
      pocket: pocket,
      actualBalance: actualBalance,
      recordedBalance: recordedBalance,
      discrepancy: discrepancy,
      potentialDuplicates: potentialDuplicates,
      recentTransactions: pocketTx.take(10).toList(),
    );
  }

  /// Resolution 1: Explicitly add a missed transaction to reconcile the balance.
  /// Never silently changes the numbers — logs a full authentic transaction.
  Future<ReconciliationRecord> resolveWithMissedTransaction({
    required Pocket pocket,
    required double actualBalance,
    required String title,
    required double amount,
    required TransactionType type,
    String? category,
    String? description,
    DateTime? date,
    String? institution,
  }) async {
    final tx = Transaction(
      id: const Uuid().v4(),
      title: title.trim().isNotEmpty ? title.trim() : 'Missed Transaction',
      amount: amount,
      type: type,
      category: category ?? (type == TransactionType.income ? 'salary' : 'other'),
      date: date ?? DateTime.now(),
      pocketId: int.tryParse(pocket.id),
      description: description ?? 'Logged during balance reconciliation',
      institution: institution ?? pocket.institutionId,
    );

    // Save transaction, which automatically adjusts pocket balance
    await _txService.addTransaction(tx);

    final updatedPocket = _pocketService.getPocketById(pocket.id) ??
        pocket.copyWith(balance: pocket.balance + (type == TransactionType.income ? amount : -amount));

    final newDiscrepancy = actualBalance - updatedPocket.balance;
    final formatter = NumberFormat('#,###');

    final record = ReconciliationRecord(
      id: const Uuid().v4(),
      pocketId: pocket.id,
      userId: 'default_user',
      actualBalance: actualBalance,
      recordedBalance: updatedPocket.balance,
      discrepancy: newDiscrepancy,
      status: ReconciliationStatus.resolvedTransaction,
      resolutionDetails:
          'Logged missed ${type.name}: "${tx.title}" (${pocket.currency} ${formatter.format(amount)}).',
      reconciledAt: DateTime.now(),
      createdAt: DateTime.now(),
    );

    await _saveRecord(record);
    return record;
  }

  /// Resolution 2: Explicitly record a dedicated "Balance Reconciliation Adjustment" transaction.
  /// Useful when difference is due to bank fees, interest, rounding, or untracked legacy difference.
  Future<ReconciliationRecord> resolveWithAdjustmentEntry({
    required Pocket pocket,
    required double actualBalance,
    required double discrepancy,
    required String reason,
    String? notes,
  }) async {
    final amount = discrepancy.abs();
    final type = discrepancy > 0 ? TransactionType.income : TransactionType.expense;
    final formatter = NumberFormat('#,###');

    final tx = Transaction(
      id: const Uuid().v4(),
      title: reason.trim().isNotEmpty ? reason.trim() : 'Reconciliation Adjustment',
      amount: amount,
      type: type,
      category: 'other',
      date: DateTime.now(),
      pocketId: int.tryParse(pocket.id),
      description:
          'Explicit balance reconciliation adjustment.\nBank: ${pocket.currency} ${formatter.format(actualBalance)} | Recorded: ${pocket.currency} ${formatter.format(pocket.balance)} | Difference: ${discrepancy > 0 ? "+" : "-"}${formatter.format(amount)}.\nReason: ${reason.trim().isNotEmpty ? reason.trim() : "Difference reconciled"}',
      institution: pocket.institutionId,
    );

    await _txService.addTransaction(tx);

    final updatedPocket = _pocketService.getPocketById(pocket.id) ??
        pocket.copyWith(balance: pocket.balance + (type == TransactionType.income ? amount : -amount));

    final record = ReconciliationRecord(
      id: const Uuid().v4(),
      pocketId: pocket.id,
      userId: 'default_user',
      actualBalance: actualBalance,
      recordedBalance: updatedPocket.balance,
      discrepancy: actualBalance - updatedPocket.balance,
      status: ReconciliationStatus.resolvedAdjustment,
      resolutionDetails:
          'Created explicit adjustment entry "${tx.title}" (${pocket.currency} ${formatter.format(amount)}).',
      reconciledAt: DateTime.now(),
      createdAt: DateTime.now(),
    );

    await _saveRecord(record);
    return record;
  }

  /// Resolution 3: Correct opening balance baseline with explicit audit reason.
  Future<ReconciliationRecord> resolveWithOpeningBalanceCorrection({
    required Pocket pocket,
    required double actualBalance,
    required double newOpeningBalance,
    required String reason,
  }) async {
    final oldBalance = pocket.balance;
    final updated = pocket.copyWith(balance: newOpeningBalance);
    await _pocketService.updatePocket(updated);

    final formatter = NumberFormat('#,###');
    final record = ReconciliationRecord(
      id: const Uuid().v4(),
      pocketId: pocket.id,
      userId: 'default_user',
      actualBalance: actualBalance,
      recordedBalance: newOpeningBalance,
      discrepancy: actualBalance - newOpeningBalance,
      status: ReconciliationStatus.resolvedOpeningBalance,
      resolutionDetails:
          'Opening balance adjusted from ${pocket.currency} ${formatter.format(oldBalance)} to ${pocket.currency} ${formatter.format(newOpeningBalance)}. Reason: $reason',
      reconciledAt: DateTime.now(),
      createdAt: DateTime.now(),
    );

    await _saveRecord(record);
    return record;
  }

  /// Resolution 4: Balances match or user verifies the reconciliation explicitly.
  Future<ReconciliationRecord> markAsVerified({
    required Pocket pocket,
    required double actualBalance,
    String? notes,
  }) async {
    final discrepancy = actualBalance - pocket.balance;
    final isMatched = discrepancy.abs() < 0.01;
    final formatter = NumberFormat('#,###');

    final record = ReconciliationRecord(
      id: const Uuid().v4(),
      pocketId: pocket.id,
      userId: 'default_user',
      actualBalance: actualBalance,
      recordedBalance: pocket.balance,
      discrepancy: discrepancy,
      status: isMatched ? ReconciliationStatus.matched : ReconciliationStatus.verified,
      resolutionDetails: isMatched
          ? 'Balances matched perfectly at ${pocket.currency} ${formatter.format(actualBalance)}.'
          : 'Manually verified with discrepancy of ${pocket.currency} ${formatter.format(discrepancy)}. Note: ${notes ?? "Verified by user"}',
      reconciledAt: DateTime.now(),
      createdAt: DateTime.now(),
    );

    await _saveRecord(record);
    return record;
  }

  /// Retrieve full reconciliation history for a pocket
  Future<List<ReconciliationRecord>> getHistory(String pocketId) async {
    try {
      final records = await _repo.getReconciliations(pocketId);
      if (records.isNotEmpty) return records;
    } catch (_) {}

    // Fallback: SharedPreferences cache
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_cachePrefix$pocketId');
      if (raw != null && raw.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
        return decoded
            .map((e) => ReconciliationRecord.fromJson(e as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => b.reconciledAt.compareTo(a.reconciledAt));
      }
    } catch (_) {}

    return [];
  }

  /// Retrieve the most recent reconciliation record for a pocket
  Future<ReconciliationRecord?> getLastReconciliation(String pocketId) async {
    try {
      final latest = await _repo.getLatestReconciliation(pocketId);
      if (latest != null) return latest;
    } catch (_) {}

    final list = await getHistory(pocketId);
    if (list.isNotEmpty) return list.first;
    return null;
  }

  Future<void> _saveRecord(ReconciliationRecord record) async {
    try {
      await _repo.saveReconciliation(record);
    } catch (_) {}

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_cachePrefix${record.pocketId}';
      final existing = await getHistory(record.pocketId);
      final updated = [record, ...existing.where((r) => r.id != record.id)];
      await prefs.setString(key, jsonEncode(updated.map((r) => r.toJson()).toList()));
    } catch (_) {}
  }
}
