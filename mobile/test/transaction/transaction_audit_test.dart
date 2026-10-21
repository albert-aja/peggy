import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:peggy/core/services/offline_sync_service.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_pocket_repository.dart';
import 'package:peggy/data/datasources/local/local_transaction_repository.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/transaction_audit_entry.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';

class MockApiForAudit implements ApiDataService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<Map<String, dynamic>> syncTransactionsBatch(List<Map<String, dynamic>> operations) async {
    return {
      'code': 200,
      'data': {'results': []},
    };
  }

  @override
  Future<List<Map<String, dynamic>>> getTransactions() async => [];

  @override
  Future<Map<String, dynamic>> updatePocket(String id, Map<String, dynamic> data) async => {};
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late AppDatabase appDatabase;
  late LocalTransactionRepository txRepo;
  late LocalPocketRepository pocketRepo;
  late PocketService pocketService;
  late TransactionService txService;
  late OfflineSyncService syncService;

  const testUser = 'user_audit_lifecycle_99';
  const pocketA = '1001';
  const pocketB = '1002';

  setUp(() async {
    appDatabase = AppDatabase();
    await appDatabase.initInMemory();

    txRepo = LocalTransactionRepository(appDatabase: appDatabase);
    pocketRepo = LocalPocketRepository(appDatabase: appDatabase);
    final mockApi = MockApiForAudit();

    pocketService = PocketService(repository: pocketRepo, api: mockApi);
    syncService = OfflineSyncService(repository: txRepo, api: mockApi);
    txService = TransactionService(
      repository: txRepo,
      api: mockApi,
      syncService: syncService,
      pocketService: pocketService,
    );
    txService.setExplicitUserId(testUser);

    // Seed test pockets
    await pocketRepo.saveAllPockets([
      const Pocket(id: pocketA, name: 'Main Wallet', type: PocketType.cash, balance: 500000.0),
      const Pocket(id: pocketB, name: 'Savings Vault', type: PocketType.bank, balance: 1000000.0),
    ], 'default_user');
    await pocketService.initialize();
  });

  tearDown(() async {
    await appDatabase.close();
  });

  group('TransactionAuditEntry Model & Diffs', () {
    test('serializes toMap and deserializes fromMap accurately', () {
      final now = DateTime(2026, 10, 18, 12, 0);
      final entry = TransactionAuditEntry(
        id: 'audit-001',
        transactionId: 'tx-001',
        userId: testUser,
        action: 'edited',
        reason: 'Price adjustment after receipt check',
        previousValues: {'amount': 45000.0, 'title': 'Coffee'},
        newValues: {'amount': 60000.0, 'title': 'Specialty Coffee'},
        balanceDelta: -15000.0,
        pocketId: 1001,
        pocketName: 'Main Wallet',
        createdAt: now,
      );

      final map = entry.toMap();
      expect(map['id'], 'audit-001');
      expect(map['action'], 'edited');
      expect(map['balance_delta'], -15000.0);

      final decoded = TransactionAuditEntry.fromMap(map);
      expect(decoded.id, 'audit-001');
      expect(decoded.transactionId, 'tx-001');
      expect(decoded.reason, 'Price adjustment after receipt check');
      expect(decoded.previousValues?['amount'], 45000.0);
      expect(decoded.newValues?['amount'], 60000.0);
      expect(decoded.balanceDelta, -15000.0);
      expect(decoded.pocketId, 1001);
      expect(decoded.pocketName, 'Main Wallet');
    });

    test('getDiffSummaries generates human-readable changes', () {
      final entry = TransactionAuditEntry(
        id: 'audit-002',
        transactionId: 'tx-002',
        userId: testUser,
        action: 'edited',
        previousValues: {
          'amount': 50000.0,
          'title': 'Kopi',
          'type': 'expense',
          'category': 'food',
        },
        newValues: {
          'amount': 75000.0,
          'title': 'Kopi & Roti',
          'type': 'expense',
          'category': 'snacks',
        },
        createdAt: DateTime.now(),
      );

      final diffs = entry.getDiffSummaries();
      expect(diffs.any((d) => d.contains('50000.0 → 75000.0')), isTrue);
      expect(diffs.any((d) => d.contains('"Kopi" → "Kopi & Roti"')), isTrue);
      expect(diffs.any((d) => d.contains('food → snacks')), isTrue);
    });

    test('action helper getters correctly identify lifecycle phases', () {
      final create = TransactionAuditEntry(id: '1', transactionId: 'tx', userId: 'u', action: 'created', createdAt: DateTime.now());
      final edit = TransactionAuditEntry(id: '2', transactionId: 'tx', userId: 'u', action: 'edited', createdAt: DateTime.now());
      final voided = TransactionAuditEntry(id: '3', transactionId: 'tx', userId: 'u', action: 'voided', createdAt: DateTime.now());
      final restore = TransactionAuditEntry(id: '4', transactionId: 'tx', userId: 'u', action: 'restored', createdAt: DateTime.now());
      final deleted = TransactionAuditEntry(id: '5', transactionId: 'tx', userId: 'u', action: 'deleted', createdAt: DateTime.now());

      expect(create.isCreation, isTrue);
      expect(edit.isEdit, isTrue);
      expect(voided.isVoid, isTrue);
      expect(restore.isRestore, isTrue);
      expect(deleted.isDelete, isTrue);
    });
  });

  group('Transaction Lifecycle & Balance Audit Trail', () {
    test('Full lifecycle: Create -> Edit amount -> Move pocket -> Void -> Restore', () async {
      // 1. Initial State: Pocket A = 500,000, Pocket B = 1,000,000
      expect(pocketService.getPocketById(pocketA)?.balance, 500000.0);
      expect(pocketService.getPocketById(pocketB)?.balance, 1000000.0);

      // 2. CREATE Expense 50,000 in Pocket A
      final tx = Transaction(
        id: 'tx-flow-101',
        title: 'Weekly Groceries',
        amount: 50000.0,
        type: TransactionType.expense,
        category: 'groceries',
        date: DateTime(2026, 10, 18, 10, 0),
        pocketId: int.parse(pocketA),
        userId: testUser,
      );
      await txService.addTransaction(tx, reason: 'Initial supermarket grocery trip');

      // Pocket A deducted by 50,000 -> 450,000
      expect(pocketService.getPocketById(pocketA)?.balance, 450000.0);

      var history = await txService.getAuditHistory(tx.id);
      expect(history.length, 1);
      expect(history[0].action, 'created');
      expect(history[0].balanceDelta, -50000.0);
      expect(history[0].reason, 'Initial supermarket grocery trip');

      // 3. EDIT: Increase amount to 80,000 (additional 30,000 expense)
      final editedTx = tx.copyWith(amount: 80000.0);
      await txService.updateTransaction(
        editedTx,
        reason: 'Added forgotten fruits from receipt',
      );

      // Net balance delta: -30,000. Pocket A: 450,000 - 30,000 = 420,000
      expect(pocketService.getPocketById(pocketA)?.balance, 420000.0);

      history = await txService.getAuditHistory(tx.id);
      expect(history.length, 2);
      expect(history[1].action, 'edited');
      expect(history[1].balanceDelta, -30000.0);
      expect(history[1].reason, 'Added forgotten fruits from receipt');

      // 4. MOVE POCKET: Switch from Pocket A to Pocket B (amount 80,000)
      final movedTx = editedTx.copyWith(pocketId: int.parse(pocketB));
      await txService.updateTransaction(
        movedTx,
        reason: 'Paid with Vault card instead of Cash',
      );

      // Pocket A refunded (+80,000) -> 500,000
      // Pocket B debited (-80,000) -> 920,000
      expect(pocketService.getPocketById(pocketA)?.balance, 500000.0);
      expect(pocketService.getPocketById(pocketB)?.balance, 920000.0);

      history = await txService.getAuditHistory(tx.id);
      expect(history.length, 3);
      expect(history[2].reason, 'Paid with Vault card instead of Cash');

      // 5. VOID Transaction: Reverses the expense from Pocket B
      await txService.voidTransaction(
        tx.id,
        reason: 'Store processed full cash refund',
        userId: testUser,
      );

      // Pocket B refunded (+80,000) -> 1,000,000
      expect(pocketService.getPocketById(pocketB)?.balance, 1000000.0);

      // Active transactions query excludes voided transaction
      expect(txService.getAllTransactions().any((t) => t.id == tx.id), isFalse);
      expect(txService.getAllTransactions(includeVoided: true).any((t) => t.id == tx.id), isTrue);

      history = await txService.getAuditHistory(tx.id);
      expect(history.length, 4);
      expect(history[3].action, 'voided');
      expect(history[3].balanceDelta, 80000.0);
      expect(history[3].reason, 'Store processed full cash refund');

      // 6. RESTORE Transaction: Re-applies the expense to Pocket B
      await txService.restoreTransaction(
        tx.id,
        reason: 'Refund was cancelled by merchant bank',
        userId: testUser,
      );

      // Pocket B debited again (-80,000) -> 920,000
      expect(pocketService.getPocketById(pocketB)?.balance, 920000.0);

      // Active transactions query now includes restored transaction
      expect(txService.getAllTransactions().any((t) => t.id == tx.id), isTrue);

      history = await txService.getAuditHistory(tx.id);
      expect(history.length, 5);
      expect(history[4].action, 'restored');
      expect(history[4].balanceDelta, -80000.0);
      expect(history[4].reason, 'Refund was cancelled by merchant bank');

      // 7. Verify all entries are persisted and ordered newest-first for user feed
      final allUserAudits = await txRepo.getAllAuditLogs(testUser);
      expect(allUserAudits.length, 5);
      expect(allUserAudits.map((a) => a.action).toList(), [
        'restored',
        'voided',
        'edited',
        'edited',
        'created',
      ]);
    });
  });
}
