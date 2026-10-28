import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:peggy/domain/services/tag_budget_service.dart';
import 'package:peggy/core/utils/tag_utils.dart';
import 'package:collection/collection.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/core/services/offline_sync_service.dart';
import 'package:peggy/data/datasources/local/local_transaction_repository.dart';
import 'package:peggy/domain/repositories/transaction_repository.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/tag_summary.dart';
import 'package:peggy/data/models/sync_outbox_item.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/transaction_category_split.dart';
import 'package:peggy/data/models/transaction_audit_entry.dart';
import 'package:peggy/data/models/transaction_search_filter.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/fraud_detection_service.dart';
import 'package:peggy/domain/services/home_widget_service.dart';
import 'package:peggy/data/datasources/local/transaction_lru_cache.dart';

class TransactionService {
  static final TransactionService _instance = TransactionService._internal();

  /// Maximum in-memory cached transactions window to eliminate memory bloat
  static const int maxCachedRecords = 500;

  final ApiDataService _api;
  final ITransactionRepository _repository;
  final OfflineSyncService _syncService;
  final PocketService _pocketService;
  final TransactionLruCache _lruCache = TransactionLruCache(maxCapacity: maxCachedRecords);

  List<Transaction> get _cachedTransactions => _lruCache.values();
  int get inMemoryCacheCount => _lruCache.length;

  factory TransactionService({
    ITransactionRepository? repository,
    ApiDataService? api,
    OfflineSyncService? syncService,
    PocketService? pocketService,
  }) {
    if (repository != null || api != null || syncService != null || pocketService != null) {
      return TransactionService._custom(
        repository ?? LocalTransactionRepository(),
        api ?? ApiDataService(),
        syncService ?? OfflineSyncService(),
        pocketService ?? PocketService(),
      );
    }
    return _instance;
  }

  TransactionService._internal()
      : _api = ApiDataService(),
        _repository = LocalTransactionRepository(),
        _syncService = OfflineSyncService(),
        _pocketService = PocketService();

  TransactionService._custom(
    this._repository,
    this._api,
    this._syncService,
    this._pocketService,
  );

  String? _explicitUserId;

  void setExplicitUserId(String? id) {
    _explicitUserId = id;
  }

  String get _activeUserId {
    if (_explicitUserId != null && _explicitUserId!.isNotEmpty) {
      return _explicitUserId!;
    }
    try {
      final session = Supabase.instance.client.auth.currentSession;
      return session?.user.id ?? 'guest_user';
    } catch (_) {
      return 'guest_user';
    }
  }

  /// Initialize: Load local SQLite transactions first (instant offline UI),
  /// then asynchronously fetch and sync remote updates if online.
  Future<void> initialize() async {
    await _loadFromLocal();
    await _syncService.refreshPendingCount();

    // Trigger background sync and server refresh (non-blocking)
    unawaited(_refreshRemote());
  }

  /// Reload transactions: load local immediately, then sync with server
  Future<void> refresh() async {
    await _loadFromLocal();
    await _syncService.refreshPendingCount();
    await _refreshRemote();
  }

  Future<void> _loadFromLocal() async {
    try {
      final local = await _repository.getTransactions(
        _activeUserId,
        includeVoided: true,
        limit: maxCachedRecords,
      );
      _lruCache.clear();
      // Insert in reverse order so newest items remain at the MRU end
      for (final tx in local.reversed) {
        _lruCache.put(tx);
      }
    } catch (_) {
      // In-memory transactions remain intact if DB read errors
    }
  }

  Future<void> _refreshRemote() async {
    try {
      // 1. Flush any pending offline mutations first
      await _syncService.syncPendingOperations(userId: _activeUserId);

      // 2. Fetch latest server transactions
      final remoteData = await _api.getTransactions();
      final remoteTransactions = <Transaction>[];

      for (final txData in remoteData) {
        final tx = _mapToTransaction(txData);
        remoteTransactions.add(tx);
      }

      // 3. Persist server records to local SQLite
      if (remoteTransactions.isNotEmpty) {
        await _repository.saveServerTransactions(remoteTransactions);
      }

      // 4. Reload local database into memory
      await _loadFromLocal();
    } catch (_) {
      // Offline mode: stay with existing local data
    }
  }

  Transaction _mapToTransaction(Map<String, dynamic> data) {
    final metadata = data['metadata'] == null || data['metadata'] == ''
        ? <String, dynamic>{}
        : data['metadata'] is String
            ? jsonDecode(data['metadata'] as String) as Map<String, dynamic>
            : Map<String, dynamic>.from(data['metadata'] as Map);
    final splits = data['splits'] ?? metadata['splits'];
    final statusStr = (data['status'] ?? 'completed').toString().toLowerCase();
    final isVoid = statusStr == 'voided' || statusStr == 'cancelled';
    return Transaction(
      id: (data['id'] ?? data['client_id'] ?? const Uuid().v4()).toString(),
      userId: _activeUserId,
      title: (data['title'] ?? data['merchant_name'] ?? '') as String,
      amount: (data['amount'] as num).toDouble(),
      type: ((data['type'] ?? data['transaction_type'] ?? 'expense') as String).toLowerCase() == 'income'
          ? TransactionType.income
          : TransactionType.expense,
      category: (data['category'] ?? 'general') as String,
      date: DateTime.parse((data['date'] ?? data['transaction_time'] ?? DateTime.now().toIso8601String()) as String),
      description: (data['description'] ?? metadata['description']) as String?,
      splits: splits == null ? null : (splits as List).map((split) =>
        TransactionCategorySplit.fromJson(Map<String, dynamic>.from(split as Map))).toList(),
      pocketId: data['pocket_id'] != null ? (data['pocket_id'] as num).toInt() : (data['pocketId'] != null ? (data['pocketId'] as num).toInt() : null),
      version: (data['version'] as int?) ?? 1,
      syncStatus: SyncStatus.synced,
      isDeleted: isVoid || data['is_deleted'] == true || data['is_deleted'] == 1,
      status: isVoid ? 'voided' : 'completed',
      correctionReason: data['correction_reason'] as String?,
    );
  }

  /// Get all active transactions (by default excludes voided unless requested)
  List<Transaction> getAllTransactions({bool includeVoided = false}) {
    final list = includeVoided
        ? _cachedTransactions.where((t) => !t.isDeleted || t.isVoided).toList()
        : _cachedTransactions.where((t) => !t.isDeleted && !t.isVoided).toList();
    return list..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Get only voided transactions
  List<Transaction> getVoidedTransactions() {
    final list = _cachedTransactions.where((t) => t.isVoided).toList();
    return list..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Get transactions for current month (excluding voided by default)
  List<Transaction> getMonthTransactions(DateTime month, {bool includeVoided = false}) {
    return _cachedTransactions.where((t) {
      if (!includeVoided && (t.isVoided || t.isDeleted)) return false;
      return t.date.year == month.year && t.date.month == month.month;
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Get recent transactions (last N, active by default)
  List<Transaction> getRecentTransactions({int limit = 5, bool includeVoided = false}) {
    final sorted = List<Transaction>.from(
      _cachedTransactions.where((t) => includeVoided ? (!t.isDeleted || t.isVoided) : (!t.isDeleted && !t.isVoided)),
    )..sort((a, b) => b.date.compareTo(a.date));
    return sorted.take(limit).toList();
  }

  /// Aggregated spending per `#tag`, optionally limited to [start]..[end] (inclusive days).
  Future<List<Transaction>> getStoredTransactions() async {
    final transactions = await _repository.getTransactions(_activeUserId);
    final result = <Transaction>[];
    for (final tx in transactions) {
      final splits = await _repository.getSplitsForTransaction(tx.id);
      result.add(tx.copyWith(splits: splits));
    }
    return result;
  }

  String get tagProfileId => _activeUserId;

  Future<void> checkTagBudgetAlerts() async {
    try {
      await TagBudgetService(tagProfileId).checkAlerts(await getStoredTransactions());
    } catch (error, stack) {
      debugPrint('Tag budget alert evaluation failed: $error\n$stack');
    }
  }

  Future<List<Transaction>> rewriteTag(String oldTag, String? newTag) async {
    final all = await getStoredTransactions();
    final originals = all.where((tx) => tx.tags.contains(TagUtils.normalize(oldTag))).toList();
    final updates = originals.map((tx) => tx.copyWith(
      description: tx.description == null ? null : TagUtils.rewrite(tx.description!, oldTag, newTag),
      splits: tx.splits?.map((split) => split.copyWith(
        note: split.note == null ? null : TagUtils.rewrite(split.note!, oldTag, newTag),
      )).toList(),
    )).toList();
    await _saveNoteEdits(originals, updates, 'Tag ${newTag == null ? 'deleted' : 'renamed/merged'}');
    return originals;
  }

  Future<void> undoTagRewrite(List<Transaction> originals) async {
    final current = {for (final tx in await getStoredTransactions()) tx.id: tx};
    final before = <Transaction>[];
    final updates = <Transaction>[];
    for (final original in originals) {
      final tx = current[original.id];
      if (tx == null || tx.version != original.version + 1) {
        throw StateError('Transaction changed since tag edit. Undo was not applied.');
      }
      before.add(tx);
      updates.add(tx.copyWith(description: original.description, splits: original.splits));
    }
    await _saveNoteEdits(before, updates, 'Undo tag edit');
  }

  Future<void> _saveNoteEdits(List<Transaction> originals, List<Transaction> updates, String reason) async {
    if (updates.isEmpty) return;
    final changed = updates.map((tx) => tx.copyWith(
      version: tx.version + 1, syncStatus: SyncStatus.pending,
      updatedAt: DateTime.now(), correctionReason: reason,
    )).toList();
    final outbox = <SyncOutboxItem>[];
    final audit = <TransactionAuditEntry>[];
    for (var i = 0; i < changed.length; i++) {
      final tx = changed[i];
      outbox.add(SyncOutboxItem(
        operationId: const Uuid().v4(), userId: tx.userId,
        entityType: 'transaction', entityId: tx.id, operationType: 'UPDATE',
        payload: tx.toMap(), version: originals[i].version,
      ));
      audit.add(TransactionAuditEntry(
        id: const Uuid().v4(), transactionId: tx.id, userId: tx.userId,
        action: 'edited', reason: reason, previousValues: originals[i].toMap(),
        newValues: tx.toMap(), balanceDelta: 0, pocketId: tx.pocketId,
        createdAt: DateTime.now(),
      ));
    }
    await _repository.updateNotesBatch(originals, changed, outbox, audit);
    await _loadFromLocal();
    await _syncService.refreshPendingCount();
    await checkTagBudgetAlerts();
  }

  List<TagSummary> getTagSummaries({DateTime? start, DateTime? end}) {
    final startDay = start == null ? null : DateTime(start.year, start.month, start.day);
    final endDay = end == null ? null : DateTime(end.year, end.month, end.day, 23, 59, 59, 999);
    return TagSummary.aggregate(_cachedTransactions.where((t) {
      if (startDay != null && t.date.isBefore(startDay)) return false;
      if (endDay != null && t.date.isAfter(endDay)) return false;
      return true;
    }));
  }

  /// Every distinct tag used on active transactions, most used first.
  List<String> getAllTags() {
    final summaries = getTagSummaries()..sort((a, b) {
      final byCount = b.count.compareTo(a.count);
      return byCount != 0 ? byCount : a.tag.compareTo(b.tag);
    });
    return summaries.map((s) => s.tag).toList();
  }

  /// Advanced search across transactions with combined filters & custom sorting.
  List<Transaction> searchTransactions(
    TransactionSearchFilter filter, {
    Map<int, String>? pocketNames,
    Map<int, PocketType>? pocketTypes,
  }) {
    // If status is explicitly specified (e.g. 'voided', 'pending', 'all'), inspect all cached.
    // Otherwise by default look across active (non-voided, non-deleted) transactions.
    final bool includeAllStatuses = filter.status != null;
    final source = includeAllStatuses
        ? _cachedTransactions.toList()
        : _cachedTransactions.where((t) => !t.isDeleted && !t.isVoided).toList();

    final results = source
        .where((t) => filter.matches(t, pocketNames: pocketNames, pocketTypes: pocketTypes))
        .toList();

    switch (filter.sortBy) {
      case SearchSortOption.dateDesc:
        results.sort((a, b) => b.date.compareTo(a.date));
        break;
      case SearchSortOption.dateAsc:
        results.sort((a, b) => a.date.compareTo(b.date));
        break;
      case SearchSortOption.amountDesc:
        results.sort((a, b) => b.amount.compareTo(a.amount));
        break;
      case SearchSortOption.amountAsc:
        results.sort((a, b) => a.amount.compareTo(b.amount));
        break;
      case SearchSortOption.merchantAsc:
        results.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
    }

    return results;
  }

  /// Calculates summary metrics for search results.
  TransactionSearchSummary getSearchSummary(List<Transaction> results) {
    double income = 0;
    double expense = 0;

    for (final tx in results) {
      if (tx.isVoided) continue; // voided tx do not impact net ledger
      if (tx.type == TransactionType.income) {
        income += tx.amount;
      } else {
        expense += tx.amount;
      }
    }

    return TransactionSearchSummary(
      totalCount: results.length,
      totalIncome: income,
      totalExpense: expense,
      netBalance: income - expense,
    );
  }


  /// Add transaction with local-first atomic commit to SQLite and Outbox,
  /// adjusts Pocket balance, and writes initial audit creation record.
  Future<String> addTransaction(Transaction transaction, {String? reason}) async {
    final txId = transaction.id.isNotEmpty ? transaction.id : const Uuid().v4();
    final userId = transaction.userId.isNotEmpty ? transaction.userId : _activeUserId;
    final resolvedSplits = transaction.splits?.map((s) => s.copyWith(transactionId: txId)).toList();

    final localTx = transaction.copyWith(
      id: txId,
      userId: userId,
      syncStatus: SyncStatus.pending,
      version: 1,
      isDeleted: false,
      status: transaction.status.isNotEmpty ? transaction.status : 'completed',
      correctionReason: reason,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      splits: resolvedSplits,
    );

    final outboxItem = SyncOutboxItem(
      operationId: const Uuid().v4(),
      userId: userId,
      entityType: 'transaction',
      entityId: txId,
      operationType: 'CREATE',
      payload: localTx.toMap(),
      version: 1,
    );

    // Apply financial balance delta to pocket if not voided
    final delta = localTx.isVoided ? 0.0 : localTx.signedAmount;
    String? pocketName;
    if (localTx.pocketId != null) {
      final pocket = await _pocketService.adjustBalance(localTx.pocketId.toString(), delta);
      pocketName = pocket?.name;
    }

    final auditEntry = TransactionAuditEntry(
      id: const Uuid().v4(),
      transactionId: txId,
      userId: userId,
      action: 'created',
      reason: reason ?? 'Transaction created',
      newValues: localTx.toMap(),
      balanceDelta: delta,
      pocketId: localTx.pocketId,
      pocketName: pocketName,
      createdAt: DateTime.now(),
    );

    // Atomic local persistence
    await _repository.saveTransactionWithOutbox(localTx, outboxItem, auditEntry: auditEntry);

    // Snapshot history before mutating the cache for behavioural fraud screening
    final historyBefore = List<Transaction>.from(_cachedTransactions);

    // Update in-memory LRU cache immediately
    _lruCache.put(localTx);
    await _syncService.refreshPendingCount();

    // Behavioural fraud detection (never blocks or fails the save)
    unawaited(FraudDetectionService().screen(localTx, historyBefore));

    // Trigger async sync in background without blocking the UI
    unawaited(_syncService.syncPendingOperations(userId: userId));

    // Update Home Screen Widget snapshot in background
    unawaited(HomeWidgetService().syncWidget());

    await checkTagBudgetAlerts();
    return txId;
  }

  /// Update transaction with correction tracking, pocket balance delta computation,
  /// preserving previous values, and logging an audit entry.
  Future<void> updateTransaction(Transaction transaction, {String? reason, Transaction? originalTx}) async {
    final userId = transaction.userId.isNotEmpty ? transaction.userId : _activeUserId;
    final original = originalTx ?? _cachedTransactions.firstWhereOrNull((t) => t.id == transaction.id);

    final newVersion = (original?.version ?? transaction.version) + 1;
    final effectiveReason = reason ?? transaction.correctionReason ?? 'Transaction updated';

    final resolvedSplits = transaction.splits?.map((s) => s.copyWith(transactionId: transaction.id)).toList();
    final updatedTx = transaction.copyWith(
      userId: userId,
      syncStatus: SyncStatus.pending,
      version: newVersion,
      correctionReason: effectiveReason,
      updatedAt: DateTime.now(),
      splits: resolvedSplits,
    );

    // Compute balance adjustments between original and updated transaction
    double netDelta = 0.0;
    String? affectedPocketName;

    final oldPocketId = original?.pocketId;
    final newPocketId = updatedTx.pocketId;
    final oldSigned = original != null ? (original.isVoided ? 0.0 : original.signedAmount) : 0.0;
    final newSigned = updatedTx.isVoided ? 0.0 : updatedTx.signedAmount;

    if (oldPocketId == newPocketId) {
      netDelta = newSigned - oldSigned;
      if (netDelta != 0.0 && newPocketId != null) {
        final p = await _pocketService.adjustBalance(newPocketId.toString(), netDelta);
        affectedPocketName = p?.name;
      }
    } else {
      // Pocket changed: reverse from old pocket, apply to new pocket
      if (oldPocketId != null && oldSigned != 0.0) {
        await _pocketService.adjustBalance(oldPocketId.toString(), -oldSigned);
      }
      if (newPocketId != null && newSigned != 0.0) {
        final p = await _pocketService.adjustBalance(newPocketId.toString(), newSigned);
        affectedPocketName = p?.name;
      }
      netDelta = newSigned;
    }

    final outboxItem = SyncOutboxItem(
      operationId: const Uuid().v4(),
      userId: userId,
      entityType: 'transaction',
      entityId: updatedTx.id,
      operationType: 'UPDATE',
      payload: updatedTx.toMap(),
      version: original?.version ?? transaction.version,
    );

    final auditEntry = TransactionAuditEntry(
      id: const Uuid().v4(),
      transactionId: updatedTx.id,
      userId: userId,
      action: 'edited',
      reason: effectiveReason,
      previousValues: original?.toMap(),
      newValues: updatedTx.toMap(),
      balanceDelta: netDelta,
      pocketId: updatedTx.pocketId,
      pocketName: affectedPocketName,
      createdAt: DateTime.now(),
    );

    // Atomic local persistence
    await _repository.updateTransactionWithOutbox(updatedTx, outboxItem, auditEntry: auditEntry);
    await checkTagBudgetAlerts();

    // Update in-memory LRU cache immediately
    _lruCache.put(updatedTx);
    await _syncService.refreshPendingCount();

    // Trigger async sync in background
    unawaited(_syncService.syncPendingOperations(userId: userId));

    // Update Home Screen Widget snapshot in background
    unawaited(HomeWidgetService().syncWidget());
  }

  /// Void transaction: marks status as 'voided', reverses pocket balance impact,
  /// and records an immutable audit log entry explaining the void reason.
  Future<void> voidTransaction(String id, {required String reason, String? userId}) async {
    var tx = _cachedTransactions.firstWhereOrNull((t) => t.id == id);
    if (tx == null) {
      final fetched = await _repository.getById(id, userId ?? _activeUserId);
      if (fetched == null) return;
      _cachedTransactions.add(fetched);
      tx = fetched;
    }

    if (tx.isVoided) return; // already voided

    final targetUserId = userId ?? (tx.userId.isNotEmpty ? tx.userId : _activeUserId);
    final reverseDelta = -tx.signedAmount;

    String? pocketName;
    if (tx.pocketId != null) {
      final p = await _pocketService.adjustBalance(tx.pocketId.toString(), reverseDelta);
      pocketName = p?.name;
    }

    final voidedTx = tx.copyWith(
      status: 'voided',
      isDeleted: true,
      correctionReason: reason,
      version: tx.version + 1,
      syncStatus: SyncStatus.pending,
      updatedAt: DateTime.now(),
    );

    final outboxItem = SyncOutboxItem(
      operationId: const Uuid().v4(),
      userId: targetUserId,
      entityType: 'transaction',
      entityId: id,
      operationType: 'VOID',
      payload: voidedTx.toMap(),
      version: voidedTx.version,
    );

    final auditEntry = TransactionAuditEntry(
      id: const Uuid().v4(),
      transactionId: id,
      userId: targetUserId,
      action: 'voided',
      reason: reason,
      previousValues: tx.toMap(),
      newValues: voidedTx.toMap(),
      balanceDelta: reverseDelta,
      pocketId: tx.pocketId,
      pocketName: pocketName,
      createdAt: DateTime.now(),
    );

    await _repository.voidTransactionWithOutbox(
      id,
      targetUserId,
      reason,
      outboxItem,
      auditEntry: auditEntry,
    );

    _lruCache.put(voidedTx);
    await _syncService.refreshPendingCount();

    unawaited(_syncService.syncPendingOperations(userId: targetUserId));
  }

  /// Restore transaction: reactivates a voided/deleted transaction,
  /// re-applies pocket balance impact, and logs a restoration audit entry.
  Future<void> restoreTransaction(String id, {required String reason, String? userId}) async {
    var tx = _cachedTransactions.firstWhereOrNull((t) => t.id == id);
    if (tx == null) {
      final fetched = await _repository.getById(id, userId ?? _activeUserId);
      if (fetched == null) return;
      _cachedTransactions.add(fetched);
      tx = fetched;
    }

    final targetUserId = userId ?? (tx.userId.isNotEmpty ? tx.userId : _activeUserId);
    final reapplyDelta = tx.signedAmount;

    String? pocketName;
    if (tx.pocketId != null) {
      final p = await _pocketService.adjustBalance(tx.pocketId.toString(), reapplyDelta);
      pocketName = p?.name;
    }

    final restoredTx = tx.copyWith(
      status: 'completed',
      isDeleted: false,
      correctionReason: reason,
      version: tx.version + 1,
      syncStatus: SyncStatus.pending,
      updatedAt: DateTime.now(),
    );

    final outboxItem = SyncOutboxItem(
      operationId: const Uuid().v4(),
      userId: targetUserId,
      entityType: 'transaction',
      entityId: id,
      operationType: 'RESTORE',
      payload: restoredTx.toMap(),
      version: restoredTx.version,
    );

    final auditEntry = TransactionAuditEntry(
      id: const Uuid().v4(),
      transactionId: id,
      userId: targetUserId,
      action: 'restored',
      reason: reason,
      previousValues: tx.toMap(),
      newValues: restoredTx.toMap(),
      balanceDelta: reapplyDelta,
      pocketId: tx.pocketId,
      pocketName: pocketName,
      createdAt: DateTime.now(),
    );

    await _repository.restoreTransactionWithOutbox(
      id,
      targetUserId,
      reason,
      outboxItem,
      auditEntry: auditEntry,
    );

    _lruCache.put(restoredTx);
    await _syncService.refreshPendingCount();

    unawaited(_syncService.syncPendingOperations(userId: targetUserId));
  }

  /// Delete transaction with local-first atomic commit to SQLite and Outbox
  Future<void> deleteTransaction(String id, {String? reason, String? userId}) async {
    final existing = _cachedTransactions.firstWhere(
      (t) => t.id == id,
      orElse: () => Transaction(
        id: id,
        title: '',
        amount: 0,
        type: TransactionType.expense,
        category: '',
        date: DateTime.now(),
      ),
    );
    final targetUserId = userId ?? (existing.userId.isNotEmpty ? existing.userId : _activeUserId);

    // Reverse pocket balance if it wasn't already voided
    if (!existing.isVoided && existing.pocketId != null) {
      await _pocketService.adjustBalance(existing.pocketId.toString(), -existing.signedAmount);
    }

    final outboxItem = SyncOutboxItem(
      operationId: const Uuid().v4(),
      userId: targetUserId,
      entityType: 'transaction',
      entityId: id,
      operationType: 'DELETE',
      payload: {'id': id, 'client_id': id},
      version: existing.version,
    );

    final auditEntry = TransactionAuditEntry(
      id: const Uuid().v4(),
      transactionId: id,
      userId: targetUserId,
      action: 'deleted',
      reason: reason ?? 'Transaction deleted',
      balanceDelta: !existing.isVoided ? -existing.signedAmount : 0.0,
      pocketId: existing.pocketId,
      createdAt: DateTime.now(),
    );

    // Atomic local persistence (soft-delete + outbox record)
    await _repository.deleteTransactionWithOutbox(id, targetUserId, outboxItem, auditEntry: auditEntry);

    // Remove from in-memory state immediately
    _lruCache.remove(id);
    await _syncService.refreshPendingCount();

    // Trigger async sync in background
    unawaited(_syncService.syncPendingOperations(userId: targetUserId));

    // Update Home Screen Widget snapshot in background
    unawaited(HomeWidgetService().syncWidget());
  }

  /// Retrieve the complete audit lifecycle history for a transaction
  Future<List<TransactionAuditEntry>> getAuditHistory(String transactionId) async {
    return await _repository.getAuditHistory(transactionId);
  }

  // Calculate total income for month
  double getTotalIncome(DateTime month) {
    return _cachedTransactions
        .where(
          (t) =>
              !t.isVoided &&
              !t.isDeleted &&
              t.type == TransactionType.income &&
              t.date.year == month.year &&
              t.date.month == month.month,
        )
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  // Calculate total expense for month
  double getTotalExpense(DateTime month) {
    return _cachedTransactions
        .where(
          (t) =>
              !t.isVoided &&
              !t.isDeleted &&
              t.type == TransactionType.expense &&
              t.date.year == month.year &&
              t.date.month == month.month,
        )
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  // Get balance
  double getBalance() {
    double income = _cachedTransactions
        .where((t) => !t.isVoided && !t.isDeleted && t.type == TransactionType.income)
        .fold(0.0, (sum, t) => sum + t.amount);
    double expense = _cachedTransactions
        .where((t) => !t.isVoided && !t.isDeleted && t.type == TransactionType.expense)
        .fold(0.0, (sum, t) => sum + t.amount);
    return income - expense;
  }

  // Get spending by category for current month
  Map<String, double> getSpendingByCategory(DateTime month) {
    Map<String, double> categorySpending = {};

    for (var transaction in _cachedTransactions) {
      if (!transaction.isVoided &&
          !transaction.isDeleted &&
          transaction.type == TransactionType.expense &&
          transaction.date.year == month.year &&
          transaction.date.month == month.month) {
        if (transaction.isSplit) {
          for (final split in transaction.splits!) {
            categorySpending[split.category] =
                (categorySpending[split.category] ?? 0) + split.amount;
          }
        } else {
          categorySpending[transaction.category] =
              (categorySpending[transaction.category] ?? 0) + transaction.amount;
        }
      }
    }

    return categorySpending;
  }

  /// Retrieve category splits from local SQLite repository
  Future<List<TransactionCategorySplit>> getSplitsForTransaction(String transactionId) async {
    return _repository.getSplitsForTransaction(transactionId);
  }

  // Clear all cached transactions (for test or session reset)
  void clearAll() {
    _lruCache.clear();
  }

  // Add cached transaction for unit testing without remote sync
  void addCachedTransactionForTesting(Transaction tx) {
    _lruCache.put(tx);
  }

  /// Dynamically stream older historical transactions from SQLite into the LRU window
  Future<List<Transaction>> fetchOlderTransactions({
    required int offset,
    int limit = 50,
    bool includeVoided = true,
  }) async {
    final older = await _repository.getTransactions(
      _activeUserId,
      includeVoided: includeVoided,
      limit: limit,
      offset: offset,
    );
    for (final tx in older) {
      _lruCache.put(tx);
    }
    return older;
  }

  /// Total count of transactions stored in SQLite (beyond active in-memory window)
  Future<int> getTotalStoredTransactionCount({bool includeVoided = true}) async {
    return await _repository.getTransactionCount(_activeUserId, includeVoided: includeVoided);
  }

  /// Export transactions to formatted CSV string
  String exportToCsv({DateTime? month, bool includeVoided = false}) {
    final list = month != null ? getMonthTransactions(month, includeVoided: includeVoided) : getAllTransactions(includeVoided: includeVoided);
    final pockets = _pocketService.getAll();
    final pocketTypes = <int, PocketType>{
      for (final p in pockets)
        if (int.tryParse(p.id) != null) int.parse(p.id): p.type,
    };
    final buffer = StringBuffer();
    buffer.writeln('ID,Date,Title,Type,Category,Amount,Status,PocketType,HasReceipt,Institution,CorrectionReason,Description');
    for (final tx in list) {
      final dateStr = tx.date.toIso8601String().split('T').first;
      final safeTitle = '"${tx.title.replaceAll('"', '""')}"';
      final type = tx.type.name;
      final safeCategory = '"${tx.category.replaceAll('"', '""')}"';
      final amount = tx.amount.toStringAsFixed(2);
      final status = tx.status;
      final pocketType = tx.pocketId != null ? (pocketTypes[tx.pocketId]?.name ?? '') : '';
      final hasReceipt = tx.hasReceipt ? 'Yes' : 'No';
      final safeInstitution = '"${(tx.institution ?? '').replaceAll('"', '""')}"';
      final safeCorrection = '"${(tx.correctionReason ?? '').replaceAll('"', '""')}"';
      final safeDesc = '"${(tx.description ?? '').replaceAll('"', '""')}"';
      buffer.writeln('${tx.id},$dateStr,$safeTitle,$type,$safeCategory,$amount,$status,$pocketType,$hasReceipt,$safeInstitution,$safeCorrection,$safeDesc');
    }
    return buffer.toString();
  }
}

/// Metrics summary for transaction search results.
class TransactionSearchSummary {
  final int totalCount;
  final double totalIncome;
  final double totalExpense;
  final double netBalance;

  const TransactionSearchSummary({
    required this.totalCount,
    required this.totalIncome,
    required this.totalExpense,
    required this.netBalance,
  });
}
