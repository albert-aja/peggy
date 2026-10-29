import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/goal.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/datasources/local/local_goal_repository.dart';
import 'package:peggy/domain/services/goal_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/supabase_database_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(
      envString:
          'SUPABASE_URL=https://mock.supabase.co\nSUPABASE_ANON_KEY=mock-anon-key\nAPI_BASE_URL=http://localhost:8080\n',
    );
    try {
      await Supabase.initialize(
        url: 'https://mock.supabase.co',
        anonKey: 'mock-anon-key',
      );
    } catch (_) {}
  });

  group('LocalGoalRepository SQLite Persistence', () {
    late AppDatabase appDb;
    late LocalGoalRepository repo;

    setUp(() async {
      appDb = AppDatabase();
      await appDb.initInMemory();
      repo = LocalGoalRepository(appDatabase: appDb);
    });

    tearDown(() async {
      final db = await appDb.database;
      try {
        await db.delete('local_goals');
      } catch (_) {}
    });

    test('Saves, retrieves, updates allocation, and soft deletes in SQLite', () async {
      final goal = Goal(
        id: 'db-goal-1',
        userId: 'user-1',
        title: 'Espresso Machine',
        description: 'Dual boiler espresso machine',
        targetAmount: 8000000.0,
        allocatedAmount: 2000000.0,
        productUrl: 'https://tokopedia.com/coffee/espresso-pro',
        priority: GoalPriority.high,
        status: GoalStatus.inProgress,
      );

      await repo.saveGoal(goal, 'user-1');
      final fetched = await repo.getGoals('user-1');
      expect(fetched.length, 1);
      expect(fetched.first.id, 'db-goal-1');
      expect(fetched.first.title, 'Espresso Machine');
      expect(fetched.first.allocatedAmount, 2000000.0);
      expect(fetched.first.productUrl, 'https://tokopedia.com/coffee/espresso-pro');

      // Update allocation
      await repo.updateGoalAllocation('db-goal-1', 4000000.0, 'user-1');
      final updated = await repo.getGoalById('db-goal-1', 'user-1');
      expect(updated?.allocatedAmount, 4000000.0);

      // Soft delete
      await repo.deleteGoal('db-goal-1', 'user-1');
      final afterDelete = await repo.getGoals('user-1');
      expect(afterDelete.isEmpty, isTrue);
    });
  });

  group('GoalService Logic & Virtual Allocation', () {
    late AppDatabase appDb;
    late LocalGoalRepository repo;
    late SupabaseDatabaseService supabaseService;
    late PocketService pocketService;
    late TransactionService txService;
    late GoalService goalService;

    setUp(() async {
      appDb = AppDatabase();
      await appDb.initInMemory();
      repo = LocalGoalRepository(appDatabase: appDb);
      supabaseService = SupabaseDatabaseService();
      pocketService = PocketService();
      txService = TransactionService();
      txService.clearAll();

      goalService = GoalService(
        localRepo: repo,
        supabaseService: supabaseService,
        pocketService: pocketService,
        txService: txService,
      );

      await pocketService.initialize();
      // Ensure at least one pocket exists with balance
      if (pocketService.getAll().isEmpty) {
        await pocketService.createPocket(
          name: 'Main Wallet',
          type: PocketType.bank,
          initialBalance: 10000000.0,
        );
      }
    });

    tearDown(() async {
      final db = await appDb.database;
      try {
        await db.delete('local_goals');
      } catch (_) {}
    });

    test('Initializes with default wishlist items when local storage is empty', () async {
      await goalService.initialize(userId: 'test_user_empty');
      expect(goalService.goals.isNotEmpty, isTrue);
      expect(goalService.totalWishlistValue, greaterThan(0));
    });

    test('projection read does not seed sample goals and reads saved goals', () async {
      expect(await goalService.getStoredGoalsForProjection(), isEmpty);
      expect(await repo.getGoals('default_user'), isEmpty);

      final saved = Goal(
        id: 'planner-goal',
        userId: 'default_user',
        title: 'Emergency reserve',
        targetAmount: 5000000,
        allocatedAmount: 1000000,
        pocketId: 'pocket-1',
        status: GoalStatus.inProgress,
      );
      await repo.saveGoal(saved, 'default_user');

      final projectedGoals = await goalService.getStoredGoalsForProjection();
      expect(projectedGoals.map((goal) => goal.id), ['planner-goal']);
    });

    test('Creates new wishlist item with product link', () async {
      await goalService.initialize(userId: 'test_creator');
      final newGoal = await goalService.createGoal(
        title: 'Sony Alpha 7 IV',
        targetAmount: 32000000.0,
        productUrl: 'https://tokopedia.com/sony/a7iv-mirrorless',
        priority: GoalPriority.urgent,
        description: 'For travel photography',
      );

      expect(newGoal.title, 'Sony Alpha 7 IV');
      expect(newGoal.productUrl, 'https://tokopedia.com/sony/a7iv-mirrorless');
      expect(newGoal.status, GoalStatus.wishlist);
      expect(newGoal.allocatedAmount, 0.0);
      expect(goalService.goals.any((g) => g.id == newGoal.id), isTrue);
    });

    test('Virtually allocates funds and transitions status to inProgress and reached', () async {
      await goalService.initialize(userId: 'test_allocator');
      final pockets = pocketService.getAll();
      final pocketId = pockets.first.id;

      final goal = await goalService.createGoal(
        title: 'Gaming Monitor',
        targetAmount: 3000000.0,
        pocketId: pocketId,
      );
      expect(goal.status, GoalStatus.wishlist);

      // 1. Allocate partial funds (status -> inProgress)
      await goalService.allocateFunds(
        goalId: goal.id,
        amount: 1500000.0,
        pocketId: pocketId,
      );

      final inProg = goalService.goals.firstWhere((g) => g.id == goal.id);
      expect(inProg.allocatedAmount, 1500000.0);
      expect(inProg.status, GoalStatus.inProgress);
      expect(inProg.percentage, 50);

      // 2. Allocate remaining funds (status -> reached)
      await goalService.allocateFunds(
        goalId: goal.id,
        amount: 1500000.0,
      );

      final reached = goalService.goals.firstWhere((g) => g.id == goal.id);
      expect(reached.allocatedAmount, 3000000.0);
      expect(reached.status, GoalStatus.reached);
      expect(reached.isFullyFunded, isTrue);

      // 3. Release partial funds (status -> back to inProgress)
      await goalService.releaseFunds(
        goalId: goal.id,
        amount: 1000000.0,
      );

      final released = goalService.goals.firstWhere((g) => g.id == goal.id);
      expect(released.allocatedAmount, 2000000.0);
      expect(released.status, GoalStatus.inProgress);
    });

    test('Marking goal as purchased records ledger transaction and completes item', () async {
      await goalService.initialize(userId: 'test_buyer');
      final pockets = pocketService.getAll();
      final pocket = pockets.first;

      final goal = await goalService.createGoal(
        title: 'Running Shoes',
        targetAmount: 1500000.0,
        initialAllocation: 1500000.0,
        pocketId: pocket.id,
        productUrl: 'https://shopee.co.id/nike/pegasus-40',
      );

      final txCountBefore = txService.getAllTransactions().length;

      await goalService.markPurchased(
        goalId: goal.id,
        createTransaction: true,
      );

      final purchased = goalService.goals.firstWhere((g) => g.id == goal.id);
      expect(purchased.status, GoalStatus.purchased);
      expect(purchased.purchasedAt, isNotNull);

      // Verify transaction was recorded
      final allTx = txService.getAllTransactions();
      expect(allTx.length, txCountBefore + 1);
      final lastTx = allTx.last;
      expect(lastTx.title, contains('Running Shoes'));
      expect(lastTx.amount, 1500000.0);
      expect(lastTx.description, contains('https://shopee.co.id/nike/pegasus-40'));
    });
  });
}
