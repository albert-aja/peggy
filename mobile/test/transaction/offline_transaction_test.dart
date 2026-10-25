import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:peggy/core/services/offline_sync_service.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_transaction_repository.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/data/models/sync_outbox_item.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/transaction_service.dart';

// Mock ApiDataService for batch sync testing
class MockApiDataService implements ApiDataService {
  List<Map<String, dynamic>> lastSentOperations = [];
  bool shouldFailNetwork = false;
  Map<String, dynamic>? customBatchResponse;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<List<Map<String, dynamic>>> getTransactions() async {
    if (shouldFailNetwork) throw Exception('Network unreachable');
    return [];
  }

  @override
  Future<Map<String, dynamic>> syncTransactionsBatch(
    List<Map<String, dynamic>> operations,
  ) async {
    if (shouldFailNetwork) {
      throw Exception('Connection timed out');
    }
    lastSentOperations = operations;

    if (customBatchResponse != null) {
      return customBatchResponse!;
    }

    // Default: all operations succeed
    final results = operations.map((op) {
      return {
        'operationId': op['operationId'],
        'clientId': op['clientId'],
        'serverTransactionId': 1001,
        'status': 'SYNCED',
        'serverVersion': (op['version'] as int? ?? 1),
        'message': 'OK',
      };
    }).toList();

    return {
      'code': 200,
      'data': {'results': results},
    };
  }

  Map<String, dynamic>? customResolveResponse;

  @override
  Future<Map<String, dynamic>> resolveConflict({
    required String operationId,
    required String clientId,
    int? serverTransactionId,
    required String resolutionType,
    required int expectedServerVersion,
    Map<String, dynamic>? localData,
  }) async {
    if (shouldFailNetwork) {
      throw Exception('Connection timed out');
    }
    if (customResolveResponse != null) {
      return customResolveResponse!;
    }
    return {
      'code': 200,
      'data': {
        'operationId': operationId,
        'clientId': clientId,
        'serverTransactionId': serverTransactionId ?? 1001,
        'status': 'SYNCED',
        'serverVersion': expectedServerVersion + 1,
        'message': 'Resolution applied',
      },
    };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late AppDatabase appDatabase;
  late LocalTransactionRepository repository;
  late MockApiDataService mockApi;
  late OfflineSyncService syncService;
  late TransactionService transactionService;

  const userA = 'user_aaa_111';
  const userB = 'user_bbb_222';

  setUp(() async {
    appDatabase = AppDatabase();
    await appDatabase.initInMemory();

    repository = LocalTransactionRepository(appDatabase: appDatabase);
    mockApi = MockApiDataService();
    syncService = OfflineSyncService(repository: repository, api: mockApi);
    transactionService = TransactionService(
      repository: repository,
      api: mockApi,
      syncService: syncService,
    );
  });

  tearDown(() async {
    await appDatabase.close();
  });

  group('Offline Transaction CRUD & Local-First Architecture', () {
    test('Creating transaction offline writes atomically to SQLite and Outbox', () async {
      final tx = Transaction(
        id: 'tx-offline-1',
        title: 'Morning Coffee',
        amount: 35000.0,
        type: TransactionType.expense,
        category: 'food',
        date: DateTime(2026, 10, 15, 9, 30),
        userId: userA,
      );

      final outboxItem = SyncOutboxItem(
        operationId: 'op-create-1',
        userId: userA,
        entityType: 'transaction',
        entityId: tx.id,
        operationType: 'CREATE',
        payload: tx.toMap(),
        version: 1,
      );

      // Atomic commit
      await repository.saveTransactionWithOutbox(tx, outboxItem);

      // Verify transaction is in SQLite
      final txList = await repository.getTransactions(userA);
      expect(txList.length, 1);
      expect(txList.first.id, 'tx-offline-1');
      expect(txList.first.title, 'Morning Coffee');
      expect(txList.first.amount, 35000.0);
      expect(txList.first.syncStatus, SyncStatus.synced);

      // Verify outbox queue has the pending operation
      final pending = await repository.getPendingOutbox(userA);
      expect(pending.length, 1);
      expect(pending.first.operationId, 'op-create-1');
      expect(pending.first.operationType, 'CREATE');
      expect(pending.first.entityId, 'tx-offline-1');
    });

    test('Editing transaction offline atomically updates local entity and appends UPDATE outbox item', () async {
      final tx = Transaction(
        id: 'tx-offline-2',
        title: 'Lunch',
        amount: 50000.0,
        type: TransactionType.expense,
        category: 'food',
        date: DateTime(2026, 10, 15, 12, 0),
        userId: userA,
      );
      final createOp = SyncOutboxItem(
        operationId: 'op-create-2',
        userId: userA,
        entityType: 'transaction',
        entityId: tx.id,
        operationType: 'CREATE',
        payload: tx.toMap(),
        version: 1,
      );
      await repository.saveTransactionWithOutbox(tx, createOp);

      // Update offline
      final updatedTx = tx.copyWith(title: 'Lunch with Client', amount: 85000.0, version: 1);
      final updateOp = SyncOutboxItem(
        operationId: 'op-update-2',
        userId: userA,
        entityType: 'transaction',
        entityId: tx.id,
        operationType: 'UPDATE',
        payload: updatedTx.toMap(),
        version: 1,
      );
      await repository.updateTransactionWithOutbox(updatedTx, updateOp);

      // Verify local transaction reflected immediately
      final stored = await repository.getById('tx-offline-2', userA);
      expect(stored, isNotNull);
      expect(stored!.title, 'Lunch with Client');
      expect(stored.amount, 85000.0);

      // Verify outbox now contains both operations
      final outbox = await repository.getPendingOutbox(userA);
      expect(outbox.length, 2);
      expect(outbox[1].operationType, 'UPDATE');
    });

    test('Deleting transaction offline marks is_deleted and records DELETE outbox item', () async {
      final tx = Transaction(
        id: 'tx-offline-3',
        title: 'Book',
        amount: 120000.0,
        type: TransactionType.expense,
        category: 'education',
        date: DateTime(2026, 10, 15, 14, 0),
        userId: userA,
      );
      final createOp = SyncOutboxItem(
        operationId: 'op-create-3',
        userId: userA,
        entityType: 'transaction',
        entityId: tx.id,
        operationType: 'CREATE',
        payload: tx.toMap(),
        version: 1,
      );
      await repository.saveTransactionWithOutbox(tx, createOp);

      // Delete offline
      final deleteOp = SyncOutboxItem(
        operationId: 'op-delete-3',
        userId: userA,
        entityType: 'transaction',
        entityId: tx.id,
        operationType: 'DELETE',
        payload: {'id': tx.id},
        version: 1,
      );
      await repository.deleteTransactionWithOutbox(tx.id, userA, deleteOp);

      // Active query excludes deleted transaction
      final activeList = await repository.getTransactions(userA);
      expect(activeList.isEmpty, isTrue);

      // Tombstone is kept in local database
      final rawTx = await repository.getById(tx.id, userA);
      expect(rawTx, isNotNull);
      expect(rawTx!.isDeleted, isTrue);

      // Outbox records the delete operation
      final outbox = await repository.getPendingOutbox(userA);
      expect(outbox.any((op) => op.operationType == 'DELETE'), isTrue);
    });

    test('Persistence survives application restart simulation', () async {
      // 1. User performs operations offline
      final tx1 = Transaction(
        id: 'tx-restart-1',
        title: 'Groceries',
        amount: 250000.0,
        type: TransactionType.expense,
        category: 'groceries',
        date: DateTime(2026, 10, 15, 15, 0),
        userId: userA,
      );
      final tx2 = Transaction(
        id: 'tx-restart-2',
        title: 'Salary Bonus',
        amount: 5000000.0,
        type: TransactionType.income,
        category: 'salary',
        date: DateTime(2026, 10, 15, 16, 0),
        userId: userA,
      );
      await repository.saveTransactionWithOutbox(
        tx1,
        SyncOutboxItem(
          operationId: 'op-r-1',
          userId: userA,
          entityType: 'transaction',
          entityId: tx1.id,
          operationType: 'CREATE',
          payload: tx1.toMap(),
          version: 1,
        ),
      );
      await repository.saveTransactionWithOutbox(
        tx2,
        SyncOutboxItem(
          operationId: 'op-r-2',
          userId: userA,
          entityType: 'transaction',
          entityId: tx2.id,
          operationType: 'CREATE',
          payload: tx2.toMap(),
          version: 1,
        ),
      );

      // 2. Simulate complete restart by instantiating a fresh repository and service
      final newRepository = LocalTransactionRepository(appDatabase: appDatabase);
      final freshList = await newRepository.getTransactions(userA);

      // Both transactions remain fully available
      expect(freshList.length, 2);
      expect(freshList.map((t) => t.id).toSet(), containsAll(['tx-restart-1', 'tx-restart-2']));

      // Pending outbox items survived restart
      final pendingCount = await newRepository.getPendingCount(userA);
      expect(pendingCount, 2);
    });
  });

  group('Synchronization Engine & Batch Protocol', () {
    test('Successful batch sync removes outbox items and transitions local status to synced', () async {
      final tx = Transaction(
        id: 'tx-sync-1',
        title: 'Dinner',
        amount: 75000.0,
        type: TransactionType.expense,
        category: 'food',
        date: DateTime.now(),
        userId: userA,
      );
      await repository.saveTransactionWithOutbox(
        tx,
        SyncOutboxItem(
          operationId: 'op-sync-1',
          userId: userA,
          entityType: 'transaction',
          entityId: tx.id,
          operationType: 'CREATE',
          payload: tx.toMap(),
          version: 1,
        ),
      );

      expect(await repository.getPendingCount(userA), 1);

      // Execute sync
      final synced = await syncService.syncPendingOperations(userId: userA);
      expect(synced, 1);

      // Outbox item is acknowledged and deleted
      expect(await repository.getPendingCount(userA), 0);

      // Local transaction is marked synced
      final stored = await repository.getById(tx.id, userA);
      expect(stored!.syncStatus, SyncStatus.synced);
      expect(syncService.syncStatus.value, SyncStatus.synced);
    });

    test('Network failure retains outbox items and sets status to failed without losing data', () async {
      mockApi.shouldFailNetwork = true;

      final tx = Transaction(
        id: 'tx-fail-1',
        title: 'Gas',
        amount: 100000.0,
        type: TransactionType.expense,
        category: 'transport',
        date: DateTime.now(),
        userId: userA,
      );
      await repository.saveTransactionWithOutbox(
        tx,
        SyncOutboxItem(
          operationId: 'op-fail-1',
          userId: userA,
          entityType: 'transaction',
          entityId: tx.id,
          operationType: 'CREATE',
          payload: tx.toMap(),
          version: 1,
        ),
      );

      // Attempt sync
      final synced = await syncService.syncPendingOperations(userId: userA);
      expect(synced, 0);

      // Outbox item is preserved
      final pending = await repository.getPendingOutbox(userA);
      expect(pending.length, 1);
      expect(pending.first.operationId, 'op-fail-1');
      expect(syncService.syncStatus.value, SyncStatus.failed);

      // Local transaction remains completely accessible
      final localTx = await repository.getById(tx.id, userA);
      expect(localTx, isNotNull);
      expect(localTx!.title, 'Gas');

      // Now restore network and retry
      mockApi.shouldFailNetwork = false;
      final retrySynced = await syncService.syncPendingOperations(userId: userA);
      expect(retrySynced, 1);
      expect(await repository.getPendingCount(userA), 0);
    });

    test('Server conflict response preserves server state and updates local conflict version', () async {
      mockApi.customBatchResponse = {
        'code': 200,
        'data': {
          'results': [
            {
              'operationId': 'op-conflict-1',
              'clientId': 'tx-conflict-1',
              'serverTransactionId': 9009,
              'status': 'CONFLICT',
              'serverVersion': 4,
              'message': 'Version conflict: server is at version 4, client reported 1',
            }
          ]
        }
      };

      final tx = Transaction(
        id: 'tx-conflict-1',
        title: 'Conflicted Item',
        amount: 20000.0,
        type: TransactionType.expense,
        category: 'shopping',
        date: DateTime.now(),
        userId: userA,
        version: 1,
      );
      await repository.saveTransactionWithOutbox(
        tx,
        SyncOutboxItem(
          operationId: 'op-conflict-1',
          userId: userA,
          entityType: 'transaction',
          entityId: tx.id,
          operationType: 'UPDATE',
          payload: tx.toMap(),
          version: 1,
        ),
      );

      await syncService.syncPendingOperations(userId: userA);

      // Local transaction updated to conflict status with server version 4
      final stored = await repository.getById(tx.id, userA);
      expect(stored!.syncStatus, SyncStatus.failed);
      expect(stored.version, 4);

      // Verify conflict was recorded to SQLite sync_conflicts table
      final conflicts = await repository.getUnresolvedConflicts();
      expect(conflicts.length, 1);
      expect(conflicts.first.clientId, 'tx-conflict-1');
      expect(conflicts.first.serverVersion, 4);
      expect(syncService.conflictCount.value, 1);
    });

    test('Sync conflicts survive application restart simulation', () async {
      mockApi.customBatchResponse = {
        'code': 200,
        'data': {
          'results': [
            {
              'operationId': 'op-conflict-survive',
              'clientId': 'tx-conflict-survive',
              'serverTransactionId': 9010,
              'status': 'CONFLICT',
              'serverVersion': 3,
              'conflictReason': 'VERSION_MISMATCH',
              'conflictingFields': ['amount'],
              'allowedResolutions': ['KEEP_LOCAL', 'KEEP_SERVER'],
              'message': 'Version conflict',
            }
          ]
        }
      };

      final tx = Transaction(
        id: 'tx-conflict-survive',
        title: 'Dinner Bill',
        amount: 85000.0,
        type: TransactionType.expense,
        category: 'food',
        date: DateTime.now(),
        userId: userA,
        version: 1,
      );
      await repository.saveTransactionWithOutbox(
        tx,
        SyncOutboxItem(
          operationId: 'op-conflict-survive',
          userId: userA,
          entityType: 'transaction',
          entityId: tx.id,
          operationType: 'UPDATE',
          payload: tx.toMap(),
          version: 1,
        ),
      );

      await syncService.syncPendingOperations(userId: userA);

      // Verify conflict recorded
      expect(await repository.getConflictCount(), 1);

      // Simulate App Restart by creating new service instances pointing to same repository
      final newSyncService = OfflineSyncService(repository: repository, api: mockApi);
      await newSyncService.refreshPendingCount();

      expect(newSyncService.conflictCount.value, 1);
      final restoredConflicts = await newSyncService.getUnresolvedConflicts();
      expect(restoredConflicts.length, 1);
      expect(restoredConflicts.first.clientId, 'tx-conflict-survive');
      expect(restoredConflicts.first.serverVersion, 3);
    });

    test('Resolving conflict with KEEP_LOCAL marks outbox processed and resolves conflict', () async {
      mockApi.customBatchResponse = {
        'code': 200,
        'data': {
          'results': [
            {
              'operationId': 'op-res-test',
              'clientId': 'tx-res-test',
              'serverTransactionId': 9011,
              'status': 'CONFLICT',
              'serverVersion': 2,
              'message': 'Version conflict',
            }
          ]
        }
      };

      final tx = Transaction(
        id: 'tx-res-test',
        title: 'Books',
        amount: 150000.0,
        type: TransactionType.expense,
        category: 'education',
        date: DateTime.now(),
        userId: userA,
        version: 1,
      );
      await repository.saveTransactionWithOutbox(
        tx,
        SyncOutboxItem(
          operationId: 'op-res-test',
          userId: userA,
          entityType: 'transaction',
          entityId: tx.id,
          operationType: 'UPDATE',
          payload: tx.toMap(),
          version: 1,
        ),
      );

      await syncService.syncPendingOperations(userId: userA);
      final conflicts = await repository.getUnresolvedConflicts();
      expect(conflicts.length, 1);

      // Resolve conflict with KEEP_LOCAL
      final ok = await syncService.resolveConflict(
        conflict: conflicts.first,
        resolutionType: 'KEEP_LOCAL',
      );
      expect(ok, isTrue);

      // Conflict should now be resolved
      expect(await repository.getConflictCount(), 0);
      expect(syncService.conflictCount.value, 0);

      // Outbox item should be removed/processed
      final remaining = await repository.getPendingOutbox(userA);
      expect(remaining.any((op) => op.operationId == 'op-res-test'), isFalse);
    });
  });

  group('Account and Session Isolation', () {
    test('Transactions and outbox operations are strictly isolated by account', () async {
      // User A creates 2 transactions
      await repository.saveTransactionWithOutbox(
        Transaction(
          id: 'tx-userA-1',
          title: 'User A Tx 1',
          amount: 10000.0,
          type: TransactionType.expense,
          category: 'food',
          date: DateTime.now(),
          userId: userA,
        ),
        SyncOutboxItem(
          operationId: 'op-userA-1',
          userId: userA,
          entityType: 'transaction',
          entityId: 'tx-userA-1',
          operationType: 'CREATE',
          payload: {},
          version: 1,
        ),
      );

      // User B creates 1 transaction
      await repository.saveTransactionWithOutbox(
        Transaction(
          id: 'tx-userB-1',
          title: 'User B Tx 1',
          amount: 90000.0,
          type: TransactionType.income,
          category: 'salary',
          date: DateTime.now(),
          userId: userB,
        ),
        SyncOutboxItem(
          operationId: 'op-userB-1',
          userId: userB,
          entityType: 'transaction',
          entityId: 'tx-userB-1',
          operationType: 'CREATE',
          payload: {},
          version: 1,
        ),
      );

      // User A only sees their own transactions
      final userAList = await repository.getTransactions(userA);
      expect(userAList.length, 1);
      expect(userAList.first.id, 'tx-userA-1');

      // User B only sees their own transactions
      final userBList = await repository.getTransactions(userB);
      expect(userBList.length, 1);
      expect(userBList.first.id, 'tx-userB-1');

      // User A outbox count is 1, User B outbox count is 1
      expect(await repository.getPendingCount(userA), 1);
      expect(await repository.getPendingCount(userB), 1);

      // Syncing for User A only flushes User A's pending work
      await syncService.syncPendingOperations(userId: userA);
      expect(await repository.getPendingCount(userA), 0);
      expect(await repository.getPendingCount(userB), 1); // User B untouched!
    });
  });
}
