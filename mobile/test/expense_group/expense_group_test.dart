import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/expense_group.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/expense_group_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://localhost:8080\n');
  });

  setUp(() async {
    await AppDatabase().initInMemory();
    ExpenseGroupService().clearMemoryForTesting();
  });

  tearDown(() async {
    await AppDatabase().close();
  });

  group('ExpenseGroup Model Tests', () {
    test('calculateSpent sums only assigned expense transactions', () {
      final now = DateTime.now();
      final group = ExpenseGroup(
        id: 'group-1',
        name: 'Bali Trip',
        targetBudget: 5000000,
        transactionIds: ['tx-1', 'tx-2', 'tx-3'],
        createdAt: now,
        updatedAt: now,
      );

      final txList = [
        Transaction(
          id: 'tx-1',
          title: 'Flight',
          amount: 1500000,
          type: TransactionType.expense,
          category: 'travel',
          date: now,
        ),
        Transaction(
          id: 'tx-2',
          title: 'Hotel',
          amount: 2000000,
          type: TransactionType.expense,
          category: 'hotel',
          date: now,
        ),
        Transaction(
          id: 'tx-3',
          title: 'Cashback',
          amount: 500000,
          type: TransactionType.income, // Income should NOT count towards expense spent
          category: 'refund',
          date: now,
        ),
        Transaction(
          id: 'tx-4',
          title: 'Unrelated Grocery',
          amount: 300000,
          type: TransactionType.expense,
          category: 'food',
          date: now,
        ),
      ];

      final spent = group.calculateSpent(txList);
      expect(spent, 3500000); // 1.5M + 2.0M

      final progress = group.budgetProgress(txList);
      expect(progress, 0.7); // 3.5M / 5.0M = 70%

      final assigned = group.getGroupTransactions(txList);
      expect(assigned.length, 3);
      expect(assigned.map((t) => t.id), containsAll(['tx-1', 'tx-2', 'tx-3']));
    });

    test('toMap and fromMap serialization preserves all fields', () {
      final now = DateTime(2026, 10, 17, 10, 0);
      final group = ExpenseGroup(
        id: 'group-test',
        userId: 'user-42',
        name: 'Wedding Preparation',
        description: 'Catering and venue',
        targetBudget: 25000000,
        iconCode: 58020,
        colorValue: 0xFFE91E63,
        transactionIds: ['tx-10', 'tx-20'],
        createdAt: now,
        updatedAt: now,
      );

      final map = group.toMap();
      final revived = ExpenseGroup.fromMap(map, transactionIds: ['tx-10', 'tx-20']);

      expect(revived.id, 'group-test');
      expect(revived.userId, 'user-42');
      expect(revived.name, 'Wedding Preparation');
      expect(revived.targetBudget, 25000000);
      expect(revived.iconCode, 58020);
      expect(revived.colorValue, 0xFFE91E63);
      expect(revived.transactionIds, ['tx-10', 'tx-20']);
    });
  });

  group('ExpenseGroupService Local Database Integration', () {
    test('Create, retrieve, update, and delete groups in SQLite', () async {
      final service = ExpenseGroupService();

      final created = await service.createGroup(
        name: 'Europe Tour',
        description: 'Summer holiday in France & Italy',
        targetBudget: 40000000,
        userId: 'test-user',
      );

      expect(created.id, isNotEmpty);
      expect(created.name, 'Europe Tour');

      final groups = await service.getGroups(userId: 'test-user', forceReload: true);
      expect(groups.length, 1);
      expect(groups.first.name, 'Europe Tour');

      // Update group
      await service.updateGroup(groups.first.copyWith(name: 'Europe Tour 2027'));
      final updatedList = await service.getGroups(userId: 'test-user', forceReload: true);
      expect(updatedList.first.name, 'Europe Tour 2027');

      // Delete group
      await service.deleteGroup(created.id);
      final emptyList = await service.getGroups(userId: 'test-user', forceReload: true);
      expect(emptyList.isEmpty, isTrue);
    });

    test('Assign and remove transactions from groups', () async {
      final service = ExpenseGroupService();

      final group = await service.createGroup(
        name: 'House Renovation',
        targetBudget: 15000000,
        userId: 'test-user',
      );

      await service.assignTransaction(group.id, 'tx-paint');
      await service.assignTransaction(group.id, 'tx-tiles');

      final loaded = await service.getGroupById(group.id);
      expect(loaded, isNotNull);
      expect(loaded!.transactionIds, containsAll(['tx-paint', 'tx-tiles']));

      final matched = service.getGroupsForTransaction('tx-paint');
      expect(matched.length, 1);
      expect(matched.first.id, group.id);

      // Remove transaction
      await service.removeTransaction(group.id, 'tx-paint');
      final afterRemove = await service.getGroupById(group.id);
      expect(afterRemove!.transactionIds, ['tx-tiles']);
    });
  });
}
