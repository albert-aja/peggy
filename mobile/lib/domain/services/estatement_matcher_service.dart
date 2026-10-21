import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/reconciliation_record.dart';
import 'package:peggy/data/models/statement_row.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/reconciliation_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';

class ImportResult {
  final int importedCount;
  final int duplicateSkippedCount;
  final double totalIncomeImported;
  final double totalExpenseImported;
  final double finalPocketBalance;
  final ReconciliationRecord? reconciliationRecord;

  ImportResult({
    required this.importedCount,
    required this.duplicateSkippedCount,
    required this.totalIncomeImported,
    required this.totalExpenseImported,
    required this.finalPocketBalance,
    this.reconciliationRecord,
  });
}

/// Service that matches statement rows against existing Peggy transactions to:
/// 1. Detect duplicates automatically
/// 2. Suggest missing transactions
/// 3. Simulate post-import pocket balance
/// 4. Atomically batch-import selected rows
class EStatementMatcherService {
  final TransactionService _txService;
  final ReconciliationService _reconciliationService;

  static final EStatementMatcherService _instance = EStatementMatcherService._internal();

  factory EStatementMatcherService({
    TransactionService? txService,
    ReconciliationService? reconciliationService,
  }) {
    if (txService != null || reconciliationService != null) {
      return EStatementMatcherService._custom(
        txService ?? TransactionService(),
        reconciliationService ?? ReconciliationService(),
      );
    }
    return _instance;
  }

  EStatementMatcherService._internal()
      : _txService = TransactionService(),
        _reconciliationService = ReconciliationService();

  EStatementMatcherService._custom(this._txService, this._reconciliationService);

  /// Performs deduplication analysis on statement rows against existing transactions for the pocket
  List<StatementRow> matchAndDeduplicate({
    required Pocket pocket,
    required List<StatementRow> rows,
  }) {
    final pId = int.tryParse(pocket.id);
    final allTx = _txService.getAllTransactions();
    final pocketTx = allTx.where((t) => t.pocketId == pId).toList();

    // Track matched transactions to avoid matching multiple rows to the same transaction
    final usedTxIds = <String>{};

    final result = <StatementRow>[];

    for (final row in rows) {
      Transaction? matchedTx;

      // Find candidates with matching type, amount within 1 cent, and date within ±2 days
      for (final tx in pocketTx) {
        if (usedTxIds.contains(tx.id)) continue;
        if (tx.type != row.type) continue;
        if ((tx.amount - row.amount).abs() > 0.01) continue;

        final dayDiff = tx.date.difference(row.date).inDays.abs();
        if (dayDiff <= 2) {
          matchedTx = tx;
          usedTxIds.add(tx.id);
          break;
        }
      }

      if (matchedTx != null) {
        final formattedDate = DateFormat('dd MMM').format(matchedTx.date);
        result.add(row.copyWith(
          isDuplicate: true,
          isSelected: false, // Don't import duplicate by default
          matchedTransaction: matchedTx,
          duplicateReason: 'Already recorded: "${matchedTx.title}" ($formattedDate)',
        ));
      } else {
        result.add(row.copyWith(
          isDuplicate: false,
          isSelected: true, // Selected for import
          matchedTransaction: null,
          duplicateReason: null,
        ));
      }
    }

    return result;
  }

  /// Calculates the simulated pocket balance if selected transactions are imported
  double calculateSimulatedBalance({
    required Pocket pocket,
    required List<StatementRow> rows,
  }) {
    double balance = pocket.balance;

    for (final row in rows) {
      if (!row.isSelected) continue;

      if (row.type == TransactionType.income) {
        balance += row.amount;
      } else {
        balance -= row.amount;
      }
    }

    return balance;
  }

  /// Batch import selected rows into Peggy
  Future<ImportResult> importSelectedTransactions({
    required Pocket pocket,
    required List<StatementRow> rows,
    required String bankName,
    bool autoReconcileIfEndingBalancePresent = true,
    double? statementEndingBalance,
  }) async {
    final selectedRows = rows.where((r) => r.isSelected).toList();
    final duplicateSkipped = rows.where((r) => r.isDuplicate && !r.isSelected).length;

    double totalIncome = 0.0;
    double totalExpense = 0.0;

    for (final row in selectedRows) {
      final tx = Transaction(
        id: const Uuid().v4(),
        title: row.description,
        amount: row.amount,
        type: row.type,
        category: row.categoryId,
        date: row.date,
        description: 'Imported from $bankName Statement' + (row.referenceNo != null ? ' (Ref: ${row.referenceNo})' : ''),
        pocketId: int.tryParse(pocket.id),
      );

      await _txService.addTransaction(
        tx,
        reason: 'E-Statement Import ($bankName)',
      );

      if (row.type == TransactionType.income) {
        totalIncome += row.amount;
      } else {
        totalExpense += row.amount;
      }
    }

    final finalBalance = pocket.balance + totalIncome - totalExpense;

    // If statement has an ending balance that matches or user requested auto-reconciliation
    ReconciliationRecord? recRecord;
    if (autoReconcileIfEndingBalancePresent && statementEndingBalance != null) {
      final discrepancy = (finalBalance - statementEndingBalance).abs();
      if (discrepancy < 0.01) {
        recRecord = await _reconciliationService.markAsVerified(
          pocket: pocket.copyWith(balance: finalBalance),
          actualBalance: statementEndingBalance,
        );
      }
    }

    return ImportResult(
      importedCount: selectedRows.length,
      duplicateSkippedCount: duplicateSkipped,
      totalIncomeImported: totalIncome,
      totalExpenseImported: totalExpense,
      finalPocketBalance: finalBalance,
      reconciliationRecord: recRecord,
    );
  }
}
