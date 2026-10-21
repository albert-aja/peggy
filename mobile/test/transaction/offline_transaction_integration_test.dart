import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:peggy/core/services/offline_sync_service.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_transaction_repository.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/transaction_service.dart';

class MockBackendServer implements ApiDataService {
  bool isOnline = true;
  final Map<String, Map<String, dynamic>> serverDatabase = {};
  final List<String> processedOperationIds = [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<List<Map<String, dynamic>>> getTransactions() async {
    if (!isOnline) throw Exception('Network unreachable');
    return serverDatabase.values.where((tx) => tx['is_deleted'] != true).toList();
  }

  @override
  Future<Map<String, dynamic>> syncTransactionsBatch(
    List<Map<String, dynamic>> operations,
  ) async {
    if (!isOnline) throw Exception('Network unreachable');

    final results = <Map<String, dynamic>>[];

    for (final op in operations) {
      final opId = op['operationId'] as String;
      final clientId = op['clientId'] as String;
      final type = op['type'] as String;

      // Idempotency check: track processed operation IDs
      processedOperationIds.add(opId);

      if (type == 'CREATE') {
        if (serverDatabase.containsKey(clientId)) {
          // Idempotent duplicate
          results.add({
            'operationId': opId,
            'clientId': clientId,
            'serverTransactionId': 100,
            'status': 'DUPLICATE',
            'serverVersion': serverDatabase[clientId]!['version'],
            'message': 'Duplicate create ignored idempotently',
          });
        } else {
          serverDatabase[clientId] = {
            'id': clientId,
            'title': op['merchantName'] ?? 'Untitled',
            'amount': op['amount'],
            'type': op['transactionType'],
            'category': op['category'],
            'date': op['transactionTime'],
            'version': 1,
            'is_deleted': false,
          };
          results.add({
            'operationId': opId,
            'clientId': clientId,
            'serverTransactionId': 101,
            'status': 'SYNCED',
            'serverVersion': 1,
            'message': 'Created',
          });
        }
      } else if (type == 'UPDATE') {
        final existing = serverDatabase[clientId];
        if (existing == null) {
          results.add({
            'operationId': opId,
            'clientId': clientId,
            'status': 'FAILED',
            'message': 'Not found',
          });
        } else {
          final serverVer = existing['version'] as int;
          final clientVer = op['version'] as int?;
          if (clientVer != null && clientVer != serverVer) {
            results.add({
              'operationId': opId,
              'clientId': clientId,
              'status': 'CONFLICT',
              'serverVersion': serverVer,
              'message': 'Version mismatch',
            });
          } else {
            existing['amount'] = op['amount'] ?? existing['amount'];
            existing['title'] = op['merchantName'] ?? existing['title'];
            existing['version'] = serverVer + 1;
            results.add({
              'operationId': opId,
              'clientId': clientId,
              'serverTransactionId': 102,
              'status': 'SYNCED',
              'serverVersion': existing['version'],
              'message': 'Updated',
            });
          }
        }
      } else if (type == 'DELETE') {
        final existing = serverDatabase[clientId];
        if (existing != null) {
          existing['is_deleted'] = true;
          existing['version'] = (existing['version'] as int) + 1;
        }
        results.add({
          'operationId': opId,
          'clientId': clientId,
          'serverTransactionId': 103,
          'status': 'SYNCED',
          'serverVersion': existing != null ? existing['version'] : 2,
          'message': 'Deleted',
        });
      }
    }

    return {
      'code': 200,
      'data': {'results': results},
    };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late AppDatabase appDatabase;
  late MockBackendServer mockServer;
  OfflineSyncService? currentSyncService;
  const activeUser = 'user_offline_flow_1';

  setUp(() async {
    appDatabase = AppDatabase();
    await appDatabase.initInMemory();
    mockServer = MockBackendServer();
  });

  tearDown(() async {
    currentSyncService?.cancelRetries();
    await appDatabase.close();
  });

  test('Full Offline-to-Online End-to-End Scenario: 3 creates -> restart -> edit & delete -> reconnect -> verified final server state', () async {
    // 1. User goes offline
    mockServer.isOnline = false;

    var repository = LocalTransactionRepository(appDatabase: appDatabase);
    var syncService = OfflineSyncService(repository: repository, api: mockServer);
    currentSyncService = syncService;
    var transactionService = TransactionService(
      repository: repository,
      api: mockServer,
      syncService: syncService,
    );
    transactionService.setExplicitUserId(activeUser);

    // 2. The user creates three transactions while offline
    final tx1Id = await transactionService.addTransaction(
      Transaction(
        id: 'tx-001',
        title: 'Electricity Bill',
        amount: 350000.0,
        type: TransactionType.expense,
        category: 'bills',
        date: DateTime(2026, 10, 15, 10, 0),
        userId: activeUser,
      ),
    );

    final tx2Id = await transactionService.addTransaction(
      Transaction(
        id: 'tx-002',
        title: 'Coffee and Snacks',
        amount: 45000.0,
        type: TransactionType.expense,
        category: 'food',
        date: DateTime(2026, 10, 15, 11, 0),
        userId: activeUser,
      ),
    );

    final tx3Id = await transactionService.addTransaction(
      Transaction(
        id: 'tx-003',
        title: 'Freelance Design Payment',
        amount: 2500000.0,
        type: TransactionType.income,
        category: 'salary',
        date: DateTime(2026, 10, 15, 12, 0),
        userId: activeUser,
      ),
    );

    expect(transactionService.getAllTransactions().length, 3);
    expect(await repository.getPendingCount(activeUser), 3);

    // 3. The application restarts (simulate fresh instance with same DB)
    repository = LocalTransactionRepository(appDatabase: appDatabase);
    syncService = OfflineSyncService(repository: repository, api: mockServer);
    currentSyncService = syncService;
    transactionService = TransactionService(
      repository: repository,
      api: mockServer,
      syncService: syncService,
    );
    transactionService.setExplicitUserId(activeUser);
    await transactionService.initialize();

    // 4. All three transactions remain visible
    final restoredList = transactionService.getAllTransactions();
    expect(restoredList.length, 3);
    expect(restoredList.map((t) => t.id).toSet(), equals({tx1Id, tx2Id, tx3Id}));

    // 5. The user edits one transaction and deletes another
    // Edit tx-002 (Coffee) -> amount increases to 60,000
    final tx2 = restoredList.firstWhere((t) => t.id == tx2Id);
    await transactionService.updateTransaction(
      tx2.copyWith(title: 'Specialty Coffee & Pastry', amount: 60000.0),
    );

    // Delete tx-001 (Electricity Bill)
    await transactionService.deleteTransaction(tx1Id);

    // Locally: only 2 active transactions remain visible (tx2 and tx3)
    final afterEditList = transactionService.getAllTransactions();
    expect(afterEditList.length, 2);
    expect(afterEditList.any((t) => t.id == tx1Id), isFalse);
    expect(afterEditList.firstWhere((t) => t.id == tx2Id).amount, 60000.0);

    // 6. The network returns
    mockServer.isOnline = true;

    // 7. The synchronization engine processes pending changes
    await syncService.syncPendingOperations(userId: activeUser);

    // 8. The server contains the correct final state without duplicate transactions
    // Server database check:
    // tx-001: deleted
    // tx-002: updated amount 60,000, version 2
    // tx-003: created amount 2,500,000, version 1
    expect(mockServer.serverDatabase['tx-001']?['is_deleted'], isTrue);
    expect(mockServer.serverDatabase['tx-002']?['amount'], 60000.0);
    expect(mockServer.serverDatabase['tx-002']?['version'], 2);
    expect(mockServer.serverDatabase['tx-003']?['amount'], 2500000.0);
    expect(mockServer.serverDatabase['tx-003']?['is_deleted'], isFalse);

    // 9. The client reflects successful synchronization
    expect(await repository.getPendingCount(activeUser), 0);
    expect(syncService.syncStatus.value, SyncStatus.synced);
    expect(syncService.pendingCount.value, 0);

    // 10. Interrupted and repeated synchronization test
    // Repeated sync invocation with empty outbox does nothing and causes no duplicates
    final repeatedCount = await syncService.syncPendingOperations(userId: activeUser);
    expect(repeatedCount, 0);
  });
}
