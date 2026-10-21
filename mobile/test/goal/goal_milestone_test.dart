import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_goal_repository.dart';
import 'package:peggy/data/models/goal.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/domain/services/goal_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/supabase_database_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/presentation/widgets/goal_milestone_detail_sheet.dart';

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

  group('Goal Milestone & Pace Diagnostics Unit Tests', () {
    test('Calculates 4 Milestone checkpoints (25% Bronze, 50% Silver, 75% Gold, 100% Diamond)', () {
      final goal = Goal(
        id: 'g-mile-1',
        userId: 'u-1',
        title: 'MacBook Pro M4',
        targetAmount: 20000000.0,
        allocatedAmount: 11000000.0, // 55% saved
      );

      final milestones = goal.milestones;
      expect(milestones.length, 4);

      // Level 1: 25% Bronze
      expect(milestones[0].level, 1);
      expect(milestones[0].targetPercentage, 25);
      expect(milestones[0].title, contains('Bronze'));
      expect(milestones[0].targetAmount, 5000000.0);
      expect(milestones[0].isAchieved, isTrue);

      // Level 2: 50% Silver
      expect(milestones[1].level, 2);
      expect(milestones[1].targetPercentage, 50);
      expect(milestones[1].title, contains('Silver'));
      expect(milestones[1].targetAmount, 10000000.0);
      expect(milestones[1].isAchieved, isTrue);

      // Level 3: 75% Gold
      expect(milestones[2].level, 3);
      expect(milestones[2].targetPercentage, 75);
      expect(milestones[2].title, contains('Gold'));
      expect(milestones[2].targetAmount, 15000000.0);
      expect(milestones[2].isAchieved, isFalse);

      // Level 4: 100% Diamond
      expect(milestones[3].level, 4);
      expect(milestones[3].targetPercentage, 100);
      expect(milestones[3].title, contains('Diamond'));
      expect(milestones[3].targetAmount, 20000000.0);
      expect(milestones[3].isAchieved, isFalse);

      // Current Milestone is Level 2 (Silver)
      expect(goal.currentMilestone?.level, 2);
      expect(goal.currentMilestone?.targetPercentage, 50);

      // Next Milestone is Level 3 (Gold)
      expect(goal.nextMilestone?.level, 3);
      expect(goal.nextMilestone?.targetPercentage, 75);
    });

    test('Savings pace and projection diagnostics calculate correctly', () {
      final targetDate = DateTime.now().add(const Duration(days: 90));
      final goal = Goal(
        id: 'g-pace',
        userId: 'u-1',
        title: 'Tokyo Trip',
        targetAmount: 30000000.0,
        allocatedAmount: 15000000.0, // remaining: 15,000,000
        targetDate: targetDate,
      );

      expect(goal.daysUntilTarget, inInclusiveRange(89, 91));
      expect(goal.monthlySavingNeeded, isNotNull);
      expect(goal.monthlySavingNeeded!, greaterThan(0));
      expect(goal.paceStatus, isNotEmpty);
    });
  });

  group('Collaborative Shared Goals & Member Contributions Tests', () {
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
    });

    test('GoalMember and GoalContribution JSON & Map serialization', () {
      const member = GoalMember(
        id: 'u-2',
        name: 'Sarah',
        email: 'sarah@example.com',
        role: 'collaborator',
        totalContributed: 500000.0,
      );
      final memberJson = member.toJson();
      expect(memberJson['id'], 'u-2');
      expect(memberJson['name'], 'Sarah');
      expect(memberJson['total_contributed'], 500000.0);

      final fromMember = GoalMember.fromJson(memberJson);
      expect(fromMember.id, 'u-2');
      expect(fromMember.name, 'Sarah');

      final contrib = GoalContribution(
        id: 'c-1',
        goalId: 'g-1',
        userId: 'u-2',
        userName: 'Sarah',
        amount: 500000.0,
        date: DateTime(2026, 10, 19),
        note: 'October savings contribution',
        sourcePocketName: 'pocket-joint',
      );
      final contribJson = contrib.toJson();
      expect(contribJson['id'], 'c-1');
      expect(contribJson['amount'], 500000.0);
      expect(contribJson['note'], 'October savings contribution');

      final fromContrib = GoalContribution.fromJson(contribJson);
      expect(fromContrib.id, 'c-1');
      expect(fromContrib.userName, 'Sarah');
    });

    test('Creates collaborative shared goal, persists members and contributions in SQLite', () async {
      await goalService.initialize(userId: 'primary_user');

      final jointPocket = await pocketService.createPocket(
        name: 'Joint Savings Fund',
        type: PocketType.bank,
        initialBalance: 60000000.0,
      );

      final created = await goalService.createGoal(
        title: 'Wedding Fund Envelope',
        targetAmount: 50000000.0,
        isShared: true,
      );

      expect(created.isShared, isTrue);
      expect(created.members.length, 1);
      expect(created.members.first.role, 'owner');

      // 1. Invite a collaborator
      await goalService.inviteCollaborator(
        goalId: created.id,
        name: 'Partner',
        email: 'partner@love.com',
        role: 'collaborator',
      );

      final withCollaborator = goalService.goals.firstWhere((g) => g.id == created.id);
      expect(withCollaborator.members.length, 2);
      expect(withCollaborator.members.any((m) => m.name == 'Partner'), isTrue);

      // 2. Add contribution from Partner
      await goalService.addContribution(
        goalId: created.id,
        amount: 12500000.0, // exactly 25% of 50M -> Bronze Milestone!
        userName: 'Partner',
        note: 'First joint deposit 💍',
        pocketId: jointPocket.id,
      );

      final updatedGoal = goalService.goals.firstWhere((g) => g.id == created.id);
      expect(updatedGoal.allocatedAmount, 12500000.0);
      expect(updatedGoal.percentage, 25);
      expect(updatedGoal.contributions.length, 1);
      expect(updatedGoal.contributions.first.userName, 'Partner');
      expect(updatedGoal.contributions.first.amount, 12500000.0);

      // Verify Bronze milestone unlocked
      expect(updatedGoal.currentMilestone?.level, 1);
      expect(updatedGoal.currentMilestone?.targetPercentage, 25);

      // Verify persistence in SQLite
      final fromDb = await repo.getGoalById(created.id, 'primary_user');
      expect(fromDb, isNotNull);
      expect(fromDb!.isShared, isTrue);
      expect(fromDb.members.length, 2);
      expect(fromDb.contributions.length, 1);

      // Verify getSharedGoals filter
      final sharedGoals = goalService.getSharedGoals();
      expect(sharedGoals.any((g) => g.id == created.id), isTrue);
    });

    test('Toggles personal goal into shared collaborative envelope', () async {
      await goalService.initialize(userId: 'test_toggle_user');
      final personalGoal = await goalService.createGoal(
        title: 'Emergency Reserve Fund',
        targetAmount: 20000000.0,
        isShared: false,
      );

      expect(personalGoal.isShared, isFalse);

      // Toggle to shared
      await goalService.toggleSharedGoal(goalId: personalGoal.id, isShared: true);
      final sharedNow = goalService.goals.firstWhere((g) => g.id == personalGoal.id);
      expect(sharedNow.isShared, isTrue);
      expect(sharedNow.members.length, 1);

      // Toggle back to personal
      await goalService.toggleSharedGoal(goalId: personalGoal.id, isShared: false);
      final personalAgain = goalService.goals.firstWhere((g) => g.id == personalGoal.id);
      expect(personalAgain.isShared, isFalse);
    });
  });

  group('GoalMilestoneDetailSheet Widget UI Tests', () {
    testWidgets('Renders milestone progress gauge, timeline, and pace metrics', (tester) async {
      final goal = Goal(
        id: 'widget-goal-1',
        userId: 'u-widget',
        title: 'Japan Autumn Trip',
        targetAmount: 40000000.0,
        allocatedAmount: 20000000.0, // 50%
        targetDate: DateTime.now().add(const Duration(days: 120)),
        isShared: true,
        members: const [
          GoalMember(id: 'u-1', name: 'Albert', role: 'owner', totalContributed: 10000000.0),
          GoalMember(id: 'u-2', name: 'Partner', role: 'collaborator', totalContributed: 10000000.0),
        ],
        contributions: [
          GoalContribution(
            id: 'c-widget',
            goalId: 'widget-goal-1',
            userId: 'u-2',
            userName: 'Partner',
            amount: 5000000.0,
            date: DateTime.now(),
            note: 'Flight tickets deposit',
          ),
        ],
      );

      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GoalMilestoneDetailSheet(goal: goal, symbol: 'Rp'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Header checks
      expect(find.text('Japan Autumn Trip'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);

      // Milestone checkpoints
      expect(find.textContaining('Bronze Starter'), findsOneWidget);
      expect(find.textContaining('Silver Halfway'), findsWidgets);
      expect(find.textContaining('Golden Horizon'), findsOneWidget);
      expect(find.textContaining('Diamond Goal'), findsOneWidget);

      // Collaborative members section
      expect(find.textContaining('Collaborative Goal Pocket'), findsOneWidget);
      expect(find.textContaining('Albert'), findsWidgets);
      expect(find.textContaining('Partner'), findsWidgets);

      // Action buttons
      expect(find.textContaining('Contribute'), findsOneWidget);
    });
  });
}
