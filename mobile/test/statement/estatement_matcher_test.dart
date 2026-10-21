import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/core/services/offline_sync_service.dart';
import 'package:peggy/data/datasources/local/local_pocket_repository.dart';
import 'package:peggy/data/datasources/local/local_transaction_repository.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/statement_row.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/estatement_matcher_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/reconciliation_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';

class MockSyncServiceForMatcher implements OfflineSyncService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;

  @override
  Future<int> syncPendingOperations({String? userId, dynamic executor}) async => 0;

  @override
  Future<void> refreshPendingCount() async {}

  @override
  final ValueNotifier<int> pendingCount = ValueNotifier<int>(0);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late AppDatabase appDatabase;
  late Pocket testPocket;
  late TransactionService txService;
  late ReconciliationService recService;
  late EStatementMatcherService matcherService;

  setUp(() async {
    appDatabase = AppDatabase();
    await appDatabase.initInMemory();

    final txRepo = LocalTransactionRepository(appDatabase: appDatabase);
    final pocketRepo = LocalPocketRepository(appDatabase: appDatabase);
    final pocketService = PocketService(repository: pocketRepo);

    testPocket = const Pocket(
      id: '2',
      name: 'BCA Account',
      type: PocketType.bank,
      currency: 'IDR',
      balance: 10000000.0,
      institutionId: 'Bank Central Asia (BCA)',
    );
    await pocketService.createPocket(
      name: testPocket.name,
      type: PocketType.bank,
      currency: testPocket.currency,
      initialBalance: testPocket.balance,
      institutionId: testPocket.institutionId,
    );

    txService = TransactionService(
      repository: txRepo,
      pocketService: pocketService,
      syncService: MockSyncServiceForMatcher(),
    );
    recService = ReconciliationService(
      pocketService: pocketService,
      txService: txService,
    );
    matcherService = EStatementMatcherService(
      txService: txService,
      reconciliationService: recService,
    );
  });

  group('EStatementMatcherService Deduplication & Reconciliation', () {
    test('Correctly identifies duplicate vs new statement rows against existing transactions', () async {
      // Seed an existing transaction in Peggy
      final existingTx = Transaction(
        id: 'tx_existing_01',
        title: 'Kopi Kenangan Senayan',
        amount: 32000.0,
        type: TransactionType.expense,
        category: 'food',
        date: DateTime(2026, 10, 14, 12, 0),
        pocketId: 2,
      );
      await txService.addTransaction(existingTx);

      // Statement contains: 1 duplicate (Kopi Kenangan on Oct 14) and 1 new (SPBU Pertamina on Oct 15)
      final rows = [
        StatementRow(
          id: 'row_1',
          date: DateTime(2026, 10, 14),
          description: 'QRIS KOPI KENANGAN SENAYAN',
          amount: 32000.0,
          type: TransactionType.expense,
          rawLine: '14/10 QRIS KOPI KENANGAN 32,000 DB',
        ),
        StatementRow(
          id: 'row_2',
          date: DateTime(2026, 10, 15),
          description: 'SPBU PERTAMINA MT HARYONO',
          amount: 150000.0,
          type: TransactionType.expense,
          rawLine: '15/10 SPBU PERTAMINA 150,000 DB',
        ),
      ];

      final processed = matcherService.matchAndDeduplicate(
        pocket: testPocket,
        rows: rows,
      );

      expect(processed.length, 2);

      // Row 1 should be flagged as duplicate and unselected
      expect(processed[0].isDuplicate, true);
      expect(processed[0].isSelected, false);
      expect(processed[0].matchedTransaction?.id, 'tx_existing_01');
      expect(processed[0].duplicateReason, contains('Already recorded'));

      // Row 2 should be flagged as new and pre-selected
      expect(processed[1].isDuplicate, false);
      expect(processed[1].isSelected, true);
      expect(processed[1].matchedTransaction, isNull);
    });

    test('Simulates post-import balance accurately', () {
      final rows = [
        StatementRow(
          id: 'r1',
          date: DateTime(2026, 10, 10),
          description: 'Salary Inflow',
          amount: 5000000.0,
          type: TransactionType.income,
          rawLine: 'salary',
          isSelected: true,
        ),
        StatementRow(
          id: 'r2',
          date: DateTime(2026, 10, 12),
          description: 'Groceries',
          amount: 1200000.0,
          type: TransactionType.expense,
          rawLine: 'groceries',
          isSelected: true,
        ),
        StatementRow(
          id: 'r3',
          date: DateTime(2026, 10, 13),
          description: 'Duplicate dinner',
          amount: 250000.0,
          type: TransactionType.expense,
          rawLine: 'duplicate',
          isSelected: false, // skipped
        ),
      ];

      // Starting balance: 10,000,000. Inflow: +5,000,000. Outflow: -1,200,000. Net: 13,800,000
      final simulated = matcherService.calculateSimulatedBalance(
        pocket: testPocket,
        rows: rows,
      );

      expect(simulated, 13800000.0);
    });

    test('Executes batch import and records transactions into Peggy', () async {
      final rows = [
        StatementRow(
          id: 'r1',
          date: DateTime(2026, 10, 11),
          description: 'Indomaret Point',
          amount: 45000.0,
          type: TransactionType.expense,
          categoryId: 'food',
          rawLine: 'indomaret',
          isSelected: true,
        ),
        StatementRow(
          id: 'r2',
          date: DateTime(2026, 10, 12),
          description: 'Transfer Masuk Bonus',
          amount: 750000.0,
          type: TransactionType.income,
          categoryId: 'salary',
          rawLine: 'bonus',
          isSelected: true,
        ),
        StatementRow(
          id: 'r3',
          date: DateTime(2026, 10, 12),
          description: 'Skipped Duplicate',
          amount: 100000.0,
          type: TransactionType.expense,
          categoryId: 'other',
          rawLine: 'skipped',
          isSelected: false,
          isDuplicate: true,
        ),
      ];

      final result = await matcherService.importSelectedTransactions(
        pocket: testPocket,
        rows: rows,
        bankName: 'BCA',
      );

      expect(result.importedCount, 2);
      expect(result.duplicateSkippedCount, 1);
      expect(result.totalExpenseImported, 45000.0);
      expect(result.totalIncomeImported, 750000.0);
      // Final balance: 10,000,000 + 750,000 - 45,000 = 10,705,000
      expect(result.finalPocketBalance, 10705000.0);
    });
  });
}
