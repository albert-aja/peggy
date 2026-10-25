import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/data/datasources/local/local_transaction_repository.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/data/models/sync_outbox_item.dart';
import 'package:peggy/data/models/sync_conflict_item.dart';
import 'package:peggy/data/models/transaction.dart';

class QueuedOperation {
  final String id;
  final String type;
  final Map<String, dynamic> payload;
  final DateTime createdAt;

  QueuedOperation({
    required this.id,
    required this.type,
    required this.payload,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'payload': payload,
    'createdAt': createdAt.toIso8601String(),
  };

  factory QueuedOperation.fromJson(Map<String, dynamic> map) {
    return QueuedOperation(
      id: map['id'] as String,
      type: map['type'] as String,
      payload: Map<String, dynamic>.from(map['payload'] as Map),
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}

class OfflineSyncService {
  static final OfflineSyncService _instance = OfflineSyncService._internal();

  final LocalTransactionRepository _repository;
  final ApiDataService _api;

  final ValueNotifier<int> pendingCount = ValueNotifier<int>(0);
  final ValueNotifier<int> conflictCount = ValueNotifier<int>(0);
  final ValueNotifier<bool> isSyncing = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isOnline = ValueNotifier<bool>(true);
  final ValueNotifier<SyncStatus> syncStatus = ValueNotifier<SyncStatus>(SyncStatus.synced);
  final ValueNotifier<String?> lastSyncError = ValueNotifier<String?>(null);

  Timer? _retryTimer;
  int _consecutiveFailures = 0;

  factory OfflineSyncService({LocalTransactionRepository? repository, ApiDataService? api}) {
    if (repository != null || api != null) {
      return OfflineSyncService._custom(
        repository ?? LocalTransactionRepository(),
        api ?? ApiDataService(),
      );
    }
    return _instance;
  }

  Future<void>? initialLoadFuture;

  OfflineSyncService._internal()
      : _repository = LocalTransactionRepository(),
        _api = ApiDataService() {
    initialLoadFuture = _loadInitialCount();
  }

  OfflineSyncService._custom(this._repository, this._api) {
    initialLoadFuture = _loadInitialCount();
  }

  String _getActiveUserId() {
    try {
      final session = Supabase.instance.client.auth.currentSession;
      return session?.user.id ?? 'guest_user';
    } catch (_) {
      return 'guest_user';
    }
  }

  Future<void> _loadInitialCount() async {
    try {
      final userId = _getActiveUserId();
      final count = await _repository.getPendingCount(userId);
      final conflicts = await _repository.getConflictCount();
      pendingCount.value = count;
      conflictCount.value = conflicts;
      syncStatus.value = conflicts > 0
          ? SyncStatus.failed
          : (count > 0 ? SyncStatus.pending : SyncStatus.synced);
    } catch (_) {
      // Ignored if database is closed or in testing environment
    }
  }

  Future<void> refreshPendingCount() async {
    try {
      final userId = _getActiveUserId();
      final count = await _repository.getPendingCount(userId);
      final conflicts = await _repository.getConflictCount();
      pendingCount.value = count;
      conflictCount.value = conflicts;
      if (!isSyncing.value) {
        syncStatus.value = conflicts > 0
            ? SyncStatus.failed
            : (count > 0 ? SyncStatus.pending : SyncStatus.synced);
      }
    } catch (_) {
      // Ignored if database is closed or in testing environment
    }
  }

  /// Replays pending outbox operations via bounded batch sync to backend
  Future<int> syncPendingOperations({
    String? userId,
    Future<bool> Function(QueuedOperation op)? executor,
  }) async {
    _retryTimer?.cancel();
    _retryTimer = null;

    while (isSyncing.value) {
      await Future.delayed(const Duration(milliseconds: 20));
    }
    isSyncing.value = true;
    lastSyncError.value = null;

    final targetUserId = userId ?? _getActiveUserId();
    int syncedCount = 0;
    List<SyncOutboxItem> pendingOps = [];

    try {
      pendingOps = await _repository.getPendingOutbox(targetUserId, limit: 100);
      if (pendingOps.isEmpty) {
        pendingCount.value = 0;
        syncStatus.value = SyncStatus.synced;
        _consecutiveFailures = 0;
        return 0;
      }

      syncStatus.value = SyncStatus.pending;

      // Handle custom executor fallback if provided (e.g. legacy mocks)
      if (executor != null) {
        for (final op in pendingOps) {
          final legacyOp = QueuedOperation(
            id: op.operationId,
            type: op.operationType,
            payload: op.payload,
            createdAt: op.createdAt,
          );
          final ok = await executor(legacyOp);
          if (ok) {
            await _repository.markOutboxProcessed(
              op.operationId,
              entityId: op.entityId,
              serverVersion: op.version,
            );
            syncedCount++;
          }
        }
        await refreshPendingCount();
        return syncedCount;
      }

      // Mark batch as PROCESSING
      final opIds = pendingOps.map((e) => e.operationId).toList();
      await _repository.markOutboxProcessing(opIds);

      // Send bounded batch to backend
      final batchPayload = pendingOps.map((e) => e.toBackendOperation()).toList();
      final response = await _api.syncTransactionsBatch(batchPayload);

      isOnline.value = true;
      _consecutiveFailures = 0;

      // Process results
      final data = response['data'] as Map<String, dynamic>? ?? response;
      final results = (data['results'] as List<dynamic>?) ?? [];

      final Map<String, Map<String, dynamic>> resultMap = {};
      for (final r in results) {
        if (r is Map<String, dynamic> && r['operationId'] != null) {
          resultMap[r['operationId'] as String] = r;
        }
      }

      for (final op in pendingOps) {
        final res = resultMap[op.operationId];
        if (res == null) continue;

        final status = (res['status'] as String?)?.toUpperCase() ?? 'SYNCED';
        final serverVersion = (res['serverVersion'] as int?) ?? op.version;

        if (status == 'SYNCED' || status == 'DUPLICATE') {
          await _repository.markOutboxProcessed(
            op.operationId,
            entityId: op.entityId,
            serverVersion: serverVersion,
          );
          syncedCount++;
        } else if (status == 'CONFLICT') {
          final serverData = (res['currentServerData'] is Map<String, dynamic>)
              ? (res['currentServerData'] as Map<String, dynamic>)
              : <String, dynamic>{};
          final conflictingFields = (res['conflictingFields'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              ['version'];
          final allowedResolutions = (res['allowedResolutions'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              ['KEEP_LOCAL', 'KEEP_SERVER'];
          final conflictReason = res['conflictReason'] as String? ?? 'VERSION_MISMATCH';

          final conflictItem = SyncConflictItem(
            id: 'conflict-${op.operationId}',
            operationId: op.operationId,
            clientId: op.entityId,
            serverTransactionId: res['serverTransactionId'] as int?,
            localPayload: op.payload,
            serverPayload: serverData,
            conflictingFields: conflictingFields,
            allowedResolutions: allowedResolutions,
            conflictReason: conflictReason,
            serverVersion: serverVersion,
            localVersion: op.version,
          );

          await _repository.saveConflict(conflictItem);
          await _repository.markTransactionConflict(op.entityId, serverVersion);
          await _repository.releaseOutboxProcessing(
            op.operationId,
            status: 'FAILED',
            error: res['message'] as String? ?? 'Version conflict detected',
          );
          lastSyncError.value = res['message'] as String? ?? 'Version conflict detected on server';
        } else {
          final errorMsg = res['message'] as String? ?? 'Operation rejected by server';
          await _repository.markOutboxFailed(op.operationId, errorMsg);
          lastSyncError.value = errorMsg;
        }
      }

      await refreshPendingCount();
      syncStatus.value = pendingCount.value > 0 ? SyncStatus.failed : SyncStatus.synced;
    } catch (e) {
      if (pendingOps.isNotEmpty) {
        final opIds = pendingOps.map((e) => e.operationId).toList();
        await _repository.markOutboxFailedBatch(opIds, 'Network error: $e');
      }
      isOnline.value = false;
      _consecutiveFailures++;
      lastSyncError.value = 'Network error: $e';
      syncStatus.value = SyncStatus.failed;
      _scheduleExponentialBackoff(targetUserId);
    } finally {
      isSyncing.value = false;
    }

    return syncedCount;
  }

  void _scheduleExponentialBackoff(String userId) {
    _retryTimer?.cancel();
    if (_consecutiveFailures > 10) return; // avoid unbounded timer

    final baseDelayMs = 1000 * pow(2, min(_consecutiveFailures, 5)).toInt();
    final jitter = Random().nextInt(500);
    final delay = Duration(milliseconds: baseDelayMs + jitter);

    _retryTimer = Timer(delay, () {
      syncPendingOperations(userId: userId);
    });
  }

  void cancelRetries() {
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  void resetSession() {
    cancelRetries();
    _consecutiveFailures = 0;
    pendingCount.value = 0;
    conflictCount.value = 0;
    syncStatus.value = SyncStatus.synced;
    lastSyncError.value = null;
  }

  /// Fetch all unresolved sync conflicts stored in SQLite
  Future<List<SyncConflictItem>> getUnresolvedConflicts() {
    return _repository.getUnresolvedConflicts();
  }

  /// Resolves an offline transaction sync conflict with server-side optimistic revalidation
  Future<bool> resolveConflict({
    required SyncConflictItem conflict,
    required String resolutionType,
  }) async {
    try {
      final response = await _api.resolveConflict(
        operationId: conflict.operationId,
        clientId: conflict.clientId,
        serverTransactionId: conflict.serverTransactionId,
        resolutionType: resolutionType,
        expectedServerVersion: conflict.serverVersion,
        localData: conflict.localPayload,
      );

      final data = response['data'] as Map<String, dynamic>? ?? response;
      final status = (data['status'] as String?)?.toUpperCase() ?? 'SYNCED';

      if (status == 'SYNCED') {
        final serverVersion = (data['serverVersion'] as int?) ?? (conflict.serverVersion + 1);

        if (resolutionType == 'KEEP_SERVER') {
          // Accept server version: update local transaction fields if server payload exists
          final serverData = data['currentServerData'] as Map<String, dynamic>? ?? conflict.serverPayload;
          if (serverData.isNotEmpty) {
            final existing = await _repository.getById(conflict.clientId, _getActiveUserId());
            if (existing != null) {
              final updatedTx = existing.copyWith(
                amount: (serverData['amount'] as num?)?.toDouble() ?? existing.amount,
                title: (serverData['merchantName'] as String?) ?? existing.title,
                version: serverVersion,
                syncStatus: SyncStatus.synced,
              );
              await _repository.updateTransactionWithOutbox(
                updatedTx,
                SyncOutboxItem(
                  operationId: 'res-outbox-${DateTime.now().millisecondsSinceEpoch}',
                  userId: _getActiveUserId(),
                  entityType: 'transaction',
                  entityId: conflict.clientId,
                  operationType: 'UPDATE',
                  payload: {},
                  version: serverVersion,
                  status: 'PROCESSED',
                ),
              );
            }
          }
        }

        await _repository.markOutboxProcessed(
          conflict.operationId,
          entityId: conflict.clientId,
          serverVersion: serverVersion,
        );
        await _repository.markConflictResolved(conflict.id, resolutionType);
        await refreshPendingCount();
        return true;
      } else if (status == 'CONFLICT') {
        // Stale preview: server state updated in the meantime
        final updatedServerVersion = (data['serverVersion'] as int?) ?? conflict.serverVersion;
        final updatedServerData = data['currentServerData'] as Map<String, dynamic>? ?? conflict.serverPayload;
        final updatedConflict = conflict.copyWith(
          serverVersion: updatedServerVersion,
          serverPayload: updatedServerData,
          conflictReason: data['conflictReason'] as String? ?? 'STALE_PREVIEW',
        );
        await _repository.saveConflict(updatedConflict);
        lastSyncError.value = data['message'] as String? ?? 'Server state updated. Please review latest changes.';
        await refreshPendingCount();
        return false;
      } else {
        lastSyncError.value = data['message'] as String? ?? 'Conflict resolution failed';
        return false;
      }
    } catch (e) {
      lastSyncError.value = 'Resolution error: $e';
      return false;
    }
  }

  // Backward compatibility methods for SharedPreferences cache
  static const String _txCacheKey = 'peggy_offline_tx_cache_v1';
  static const String _pocketCacheKey = 'peggy_offline_pocket_cache_v1';

  Future<void> cacheTransactions(List<Map<String, dynamic>> transactions) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_txCacheKey, jsonEncode(transactions));
  }

  Future<List<Map<String, dynamic>>> getCachedTransactions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_txCacheKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  Future<void> cachePockets(List<Map<String, dynamic>> pockets) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pocketCacheKey, jsonEncode(pockets));
  }

  Future<List<Map<String, dynamic>>> getCachedPockets() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_pocketCacheKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }
}
