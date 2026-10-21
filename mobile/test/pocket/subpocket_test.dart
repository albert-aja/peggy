import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_pocket_repository.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/subpocket.dart';
import 'package:peggy/domain/models/pocket_allocation_summary.dart';
import 'package:peggy/domain/services/pocket_service.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(
      envString:
          'SUPABASE_URL=https://placeholder.supabase.co\nSUPABASE_ANON_KEY=placeholder-anon-key\nAPI_BASE_URL=http://localhost:8080\n',
    );
  });

  group('Subpocket Model Tests', () {
    test('Subpocket serializes and deserializes correctly with SubpocketType', () {
      final json = {
        'id': 'sub-1',
        'pocket_id': '1',
        'name': 'Groceries',
        'balance': 350000.0,
        'target_amount': 500000.0,
        'type': 'spending',
        'created_at': '2026-10-15T10:00:00.000Z',
      };

      final sub = Subpocket.fromJson(json);
      expect(sub.id, 'sub-1');
      expect(sub.pocketId, '1');
      expect(sub.name, 'Groceries');
      expect(sub.balance, 350000.0);
      expect(sub.targetAmount, 500000.0);
      expect(sub.type, SubpocketType.spending);
      expect(sub.isFlexibleSpending, true);
      expect(sub.isReservation, false);
      expect(sub.percentage, 70);
      expect(sub.formattedBalance('Rp'), contains('350,000'));
      expect(sub.formattedTarget('Rp'), contains('500,000'));

      final map = sub.toMap();
      final fromMap = Subpocket.fromMap(map);
      expect(fromMap.id, sub.id);
      expect(fromMap.name, sub.name);
      expect(fromMap.balance, sub.balance);
      expect(fromMap.type, SubpocketType.spending);
    });

    test('SubpocketType heuristics correctly classify reservations and goals from names', () {
      final bill = Subpocket.fromJson({'id': 'b1', 'pocket_id': '1', 'name': 'Electricity Bill'});
      expect(bill.type, SubpocketType.bill);
      expect(bill.isReservation, true);

      final saving = Subpocket.fromJson({'id': 's1', 'pocket_id': '1', 'name': 'Emergency Fund Saving'});
      expect(saving.type, SubpocketType.savings);
      expect(saving.isSavingsOrGoal, true);

      final goal = Subpocket.fromJson({'id': 'g1', 'pocket_id': '1', 'name': 'Bali Holiday Trip'});
      expect(goal.type, SubpocketType.goal);
      expect(goal.isSavingsOrGoal, true);

      final food = Subpocket.fromJson({'id': 'f1', 'pocket_id': '1', 'name': 'Food & Snacks'});
      expect(food.type, SubpocketType.spending);
      expect(food.isFlexibleSpending, true);
    });

    test('Subpocket progress handles zero target gracefully', () {
      const sub = Subpocket(id: 'sub-2', pocketId: '1', name: 'Open Pot', balance: 100000, targetAmount: 0);
      expect(sub.progress, 0.0);
      expect(sub.percentage, 0);
    });
  });

  group('PocketAllocationSummary Calculation Tests', () {
    test('Calculates actual balance, unallocated, bill reservations, and available-to-spend correctly', () {
      final subpockets = [
        const Subpocket(
          id: 's1',
          pocketId: 'p1',
          name: 'Apartment Rent',
          balance: 1500000.0,
          targetAmount: 1500000.0,
          type: SubpocketType.bill,
        ),
        const Subpocket(
          id: 's2',
          pocketId: 'p1',
          name: 'Food & Dining',
          balance: 1000000.0,
          targetAmount: 1200000.0,
          type: SubpocketType.spending,
        ),
        const Subpocket(
          id: 's3',
          pocketId: 'p1',
          name: 'Emergency Savings',
          balance: 500000.0,
          targetAmount: 5000000.0,
          type: SubpocketType.savings,
        ),
      ];

      // Actual bank balance is Rp 5,000,000
      final summary = PocketAllocationSummary.calculate(
        actualBalance: 5000000.0,
        subpockets: subpockets,
      );

      expect(summary.actualBalance, 5000000.0);
      expect(summary.totalAllocated, 3000000.0);
      // Unallocated money that hasn't been assigned any job yet:
      expect(summary.unallocatedBalance, 2000000.0);
      // Committed reservations for bills (cannot be spent freely):
      expect(summary.totalReservedBills, 1500000.0);
      // Protected savings / goals:
      expect(summary.totalSavingsAndGoals, 500000.0);
      // Flexible spending allocations:
      expect(summary.totalFlexibleSpending, 1000000.0);
      // Available to spend estimate: Actual (5M) - Bills (1.5M) - Savings (0.5M) = 3M
      // (which equals Unallocated 2M + Flexible Food 1M):
      expect(summary.availableToSpend, 3000000.0);
      expect(summary.isOverallocated, false);
      expect(summary.overallocatedAmount, 0.0);
    });

    test('Identifies over-allocation when envelopes exceed actual account balance', () {
      final subpockets = [
        const Subpocket(id: 's1', pocketId: 'p1', name: 'Rent', balance: 3500000.0, type: SubpocketType.bill),
        const Subpocket(id: 's2', pocketId: 'p1', name: 'Food', balance: 2000000.0, type: SubpocketType.spending),
      ];

      // Actual balance is only 4,000,000 but envelopes total 5,500,000
      final summary = PocketAllocationSummary.calculate(
        actualBalance: 4000000.0,
        subpockets: subpockets,
      );

      expect(summary.isOverallocated, true);
      expect(summary.overallocatedAmount, 1500000.0);
      expect(summary.unallocatedBalance, -1500000.0);
      // Available to spend takes into account the deficit:
      expect(summary.availableToSpend, 500000.0); // 4M - 3.5M bills
    });
  });

  group('LocalPocketRepository SQLite Tests', () {
    late AppDatabase appDb;
    late LocalPocketRepository repo;

    setUp(() async {
      appDb = AppDatabase();
      await appDb.initInMemory();
      repo = LocalPocketRepository(appDatabase: appDb);
    });

    tearDown(() async {
      await appDb.close();
    });

    test('Saves and retrieves pockets and subpockets in SQLite', () async {
      const pocket = Pocket(
        id: 'db-p1',
        name: 'Emergency Fund',
        type: PocketType.bank,
        balance: 10000000.0,
        currency: 'IDR',
        institutionId: 'Bank Mandiri',
      );

      await repo.saveAllPockets([pocket], 'user-1');
      final fetchedPockets = await repo.getPockets('user-1');
      expect(fetchedPockets.length, 1);
      expect(fetchedPockets.first.name, 'Emergency Fund');
      expect(fetchedPockets.first.balance, 10000000.0);

      const sub1 = Subpocket(
        id: 'db-sub-1',
        pocketId: 'db-p1',
        name: 'Medical Reserve',
        balance: 3000000.0,
        targetAmount: 5000000.0,
        type: SubpocketType.bill,
      );
      const sub2 = Subpocket(
        id: 'db-sub-2',
        pocketId: 'db-p1',
        name: 'Car Repair',
        balance: 2000000.0,
        targetAmount: 3000000.0,
        type: SubpocketType.goal,
      );

      await repo.saveSubpocket(sub1);
      await repo.saveSubpocket(sub2);

      final fetchedSubs = await repo.getSubpockets('db-p1');
      expect(fetchedSubs.length, 2);
      expect(fetchedSubs.map((s) => s.name), containsAll(['Medical Reserve', 'Car Repair']));
      expect(fetchedSubs.firstWhere((s) => s.id == 'db-sub-1').type, SubpocketType.bill);

      // Update subpocket
      await repo.updateSubpocket(sub1.copyWith(balance: 4000000.0));
      final updatedSubs = await repo.getSubpockets('db-p1');
      expect(updatedSubs.firstWhere((s) => s.id == 'db-sub-1').balance, 4000000.0);

      // Delete subpocket
      await repo.deleteSubpocket('db-sub-2');
      final remainingSubs = await repo.getSubpockets('db-p1');
      expect(remainingSubs.length, 1);
      expect(remainingSubs.first.id, 'db-sub-1');
    });
  });

  group('PocketService Subpocket & Allocation Logic Tests', () {
    test('Allocation & Deallocation preserves actual account balance while tracking unallocated money', () async {
      final service = PocketService();
      await service.initialize();

      // Create a test pocket with Rp 2,000,000 actual bank balance
      final pocket = await service.createPocket(
        name: 'BCA Main Account',
        type: PocketType.bank,
        initialBalance: 2000000.0,
        currency: 'IDR',
      );

      // Create a test subpocket envelope for Vacation
      final sub = await service.createSubpocket(
        pocketId: pocket.id,
        name: 'Vacation Envelope',
        targetAmount: 1000000.0,
        initialBalance: 0.0,
        type: SubpocketType.goal,
      );

      expect(sub.balance, 0.0);
      // Master pocket actual balance at bank is 2,000,000
      expect(service.getPocketById(pocket.id)?.balance, 2000000.0);

      // Initial allocation summary: 2,000,000 actual balance, 2,000,000 unallocated
      var summary = service.getAllocationSummary(service.getPocketById(pocket.id)!);
      expect(summary.actualBalance, 2000000.0);
      expect(summary.totalAllocated, 0.0);
      expect(summary.unallocatedBalance, 2000000.0);

      // Allocate 500,000 from unallocated cash to subpocket
      await service.allocateFunds(
        pocketId: pocket.id,
        subpocketId: sub.id,
        amount: 500000.0,
      );

      final subsAfterAlloc = await service.getSubpockets(pocket.id);
      final subAfterAlloc = subsAfterAlloc.firstWhere((s) => s.id == sub.id);
      expect(subAfterAlloc.balance, 500000.0);

      // CRITICAL: Master pocket actual balance is STILL 2,000,000.0 (Bank truth is preserved!)
      expect(service.getPocketById(pocket.id)?.balance, 2000000.0);

      // Allocation summary reflects the new allocation:
      summary = service.getAllocationSummary(service.getPocketById(pocket.id)!);
      expect(summary.totalAllocated, 500000.0);
      expect(summary.unallocatedBalance, 1500000.0);
      expect(summary.availableToSpend, 1500000.0); // 2M - 500k goal = 1.5M available

      // Deallocate 200,000 from subpocket back to unallocated pool
      await service.deallocateFunds(
        pocketId: pocket.id,
        subpocketId: sub.id,
        amount: 200000.0,
      );

      final subsAfterDealloc = await service.getSubpockets(pocket.id);
      final subAfterDealloc = subsAfterDealloc.firstWhere((s) => s.id == sub.id);
      expect(subAfterDealloc.balance, 300000.0);

      // Actual bank balance remains 2,000,000.0
      expect(service.getPocketById(pocket.id)?.balance, 2000000.0);

      summary = service.getAllocationSummary(service.getPocketById(pocket.id)!);
      expect(summary.totalAllocated, 3000000.0 / 10); // 300,000
      expect(summary.unallocatedBalance, 1700000.0);

      // Validation: Attempting to allocate more than unallocated balance throws ArgumentError
      expect(
        () => service.allocateFunds(
          pocketId: pocket.id,
          subpocketId: sub.id,
          amount: 5000000.0,
        ),
        throwsArgumentError,
      );

      // Validation: Attempting to deallocate more than subpocket balance throws ArgumentError
      expect(
        () => service.deallocateFunds(
          pocketId: pocket.id,
          subpocketId: sub.id,
          amount: 1000000.0,
        ),
        throwsArgumentError,
      );

      // Test autoDistributeToBillsAndGoals
      final billSub = await service.createSubpocket(
        pocketId: pocket.id,
        name: 'Electricity Bill',
        targetAmount: 400000.0,
        initialBalance: 0.0,
        type: SubpocketType.bill,
      );

      final fundedCount = await service.autoDistributeToBillsAndGoals(pocket.id);
      expect(fundedCount, greaterThanOrEqualTo(1));

      final subsAfterAuto = await service.getSubpockets(pocket.id);
      final fundedBill = subsAfterAuto.firstWhere((s) => s.id == billSub.id);
      expect(fundedBill.balance, 400000.0); // Fulfilled up to target

      // Clean up
      await service.deleteSubpocket(sub.id, pocket.id);
      await service.deleteSubpocket(billSub.id, pocket.id);
      await service.deletePocket(pocket.id);
    });
  });
}
