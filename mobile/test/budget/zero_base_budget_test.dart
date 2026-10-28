import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:peggy/data/models/zero_base_budget_plan.dart';
import 'package:peggy/domain/services/category_budget_service.dart';
import 'package:peggy/domain/services/goal_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/scheduler_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/domain/services/zero_base_budget_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/presentation/screens/zero_base_budget_wizard_screen.dart';
import 'package:peggy/presentation/widgets/zero_base_budget_card.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(
      envString:
          'API_BASE_URL=http://localhost:8080\nSUPABASE_URL=http://localhost:54321\nSUPABASE_ANON_KEY=mock-key',
    );
  });

  group('ZeroBaseBudgetPlan Model & Invariant Calculus', () {
    test('ZeroBaseAllocationItem serialization preserves all fields', () {
      const item = ZeroBaseAllocationItem(
        id: 'alloc_1',
        targetId: 'rent',
        name: 'Apartment Rent',
        bucketType: ZeroBaseBucketType.fixedBill,
        allocatedAmount: 3000000.0,
        icon: 'home',
        notes: 'Due on 1st of each month',
      );

      final json = item.toJson();
      final restored = ZeroBaseAllocationItem.fromJson(json);

      expect(restored.id, 'alloc_1');
      expect(restored.targetId, 'rent');
      expect(restored.name, 'Apartment Rent');
      expect(restored.bucketType, ZeroBaseBucketType.fixedBill);
      expect(restored.allocatedAmount, 3000000.0);
      expect(restored.icon, 'home');
      expect(restored.notes, 'Due on 1st of each month');
    });

    test('ZeroBaseBudgetPlan computes bucket subtotals and zero-base invariant correctly', () {
      final now = DateTime(2026, 10, 1);
      final plan = ZeroBaseBudgetPlan(
        id: 'plan_2026_10',
        monthKey: '2026-10',
        declaredIncome: 10000000.0,
        fundingPocketId: 'pocket_bca',
        allocations: const [
          // Fixed bills: 4.000.000 (40%)
          ZeroBaseAllocationItem(
            id: '1',
            targetId: 'rent',
            name: 'Rent',
            bucketType: ZeroBaseBucketType.fixedBill,
            allocatedAmount: 3000000.0,
          ),
          ZeroBaseAllocationItem(
            id: '2',
            targetId: 'utilities',
            name: 'Electricity & Water',
            bucketType: ZeroBaseBucketType.fixedBill,
            allocatedAmount: 1000000.0,
          ),
          // Variable living: 3.500.000 (35%)
          ZeroBaseAllocationItem(
            id: '3',
            targetId: 'food',
            name: 'Dining & Groceries',
            bucketType: ZeroBaseBucketType.categoryExpense,
            allocatedAmount: 2500000.0,
          ),
          ZeroBaseAllocationItem(
            id: '4',
            targetId: 'transport',
            name: 'Transportation',
            bucketType: ZeroBaseBucketType.categoryExpense,
            allocatedAmount: 1000000.0,
          ),
          // Goal savings: 2.500.000 (25%)
          ZeroBaseAllocationItem(
            id: '5',
            targetId: 'emergency_fund',
            name: 'Emergency Cushion',
            bucketType: ZeroBaseBucketType.goalSavings,
            allocatedAmount: 2500000.0,
          ),
        ],
        createdAt: now,
        updatedAt: now,
      );

      expect(plan.totalFixedBills, 4000000.0);
      expect(plan.totalCategoryExpenses, 3500000.0);
      expect(plan.totalGoalSavings, 2500000.0);
      expect(plan.totalAllocated, 10000000.0);
      expect(plan.unallocatedCash, 0.0);
      expect(plan.isZeroBaseAchieved, isTrue);

      expect(plan.fixedBillsPercentage, 40.0);
      expect(plan.categoryExpensesPercentage, 35.0);
      expect(plan.goalSavingsPercentage, 25.0);
      expect(plan.allocatedPercentage, 100.0);

      final json = plan.toJson();
      final restored = ZeroBaseBudgetPlan.fromJson(json);
      expect(restored.monthKey, '2026-10');
      expect(restored.declaredIncome, 10000000.0);
      expect(restored.isZeroBaseAchieved, isTrue);
      expect(restored.allocations.length, 5);
    });

    test('ZeroBaseBudgetPlan detects unallocated surplus and over-budget deficit', () {
      final now = DateTime.now();
      // Surplus case: 1.500.000 unallocated
      final surplusPlan = ZeroBaseBudgetPlan(
        id: 'surplus',
        monthKey: '2026-10',
        declaredIncome: 10000000.0,
        allocations: const [
          ZeroBaseAllocationItem(
            id: '1',
            targetId: 'food',
            name: 'Food',
            bucketType: ZeroBaseBucketType.categoryExpense,
            allocatedAmount: 8500000.0,
          ),
        ],
        createdAt: now,
        updatedAt: now,
      );

      expect(surplusPlan.totalAllocated, 8500000.0);
      expect(surplusPlan.unallocatedCash, 1500000.0);
      expect(surplusPlan.isZeroBaseAchieved, isFalse);

      // Deficit case: 1.000.000 over budget
      final deficitPlan = ZeroBaseBudgetPlan(
        id: 'deficit',
        monthKey: '2026-10',
        declaredIncome: 10000000.0,
        allocations: const [
          ZeroBaseAllocationItem(
            id: '1',
            targetId: 'food',
            name: 'Food',
            bucketType: ZeroBaseBucketType.categoryExpense,
            allocatedAmount: 11000000.0,
          ),
        ],
        createdAt: now,
        updatedAt: now,
      );

      expect(deficitPlan.totalAllocated, 11000000.0);
      expect(deficitPlan.unallocatedCash, -1000000.0);
      expect(deficitPlan.isZeroBaseAchieved, isFalse);
    });
  });

  group('ZeroBaseBudgetService Logic & Envelope Sweep Calculus', () {
    late ZeroBaseBudgetService service;

    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
      service = ZeroBaseBudgetService();
    });

    test('generateDraftPlan builds complete draft with all 3 pillars', () async {
      final draft = await service.generateDraftPlan(
        monthKey: '2026-10',
        declaredIncome: 12000000.0,
      );

      expect(draft.monthKey, '2026-10');
      expect(draft.declaredIncome, 12000000.0);
      expect(draft.allocations, isNotEmpty);

      final hasFixed = draft.allocations.any((a) => a.bucketType == ZeroBaseBucketType.fixedBill);
      final hasCategory = draft.allocations.any((a) => a.bucketType == ZeroBaseBucketType.categoryExpense);
      final hasGoal = draft.allocations.any((a) => a.bucketType == ZeroBaseBucketType.goalSavings);

      expect(hasFixed, isTrue);
      expect(hasCategory, isTrue);
      expect(hasGoal, isTrue);
    });

    test('sweepRemainderToTarget allocates exact surplus into target to hit Rp 0', () {
      final now = DateTime.now();
      final unallocatedPlan = ZeroBaseBudgetPlan(
        id: 'sweep_test',
        monthKey: '2026-10',
        declaredIncome: 10000000.0,
        allocations: const [
          ZeroBaseAllocationItem(
            id: 'item_rent',
            targetId: 'rent',
            name: 'Rent',
            bucketType: ZeroBaseBucketType.fixedBill,
            allocatedAmount: 4000000.0,
          ),
          ZeroBaseAllocationItem(
            id: 'item_food',
            targetId: 'food',
            name: 'Food',
            bucketType: ZeroBaseBucketType.categoryExpense,
            allocatedAmount: 3000000.0,
          ),
          ZeroBaseAllocationItem(
            id: 'item_goal',
            targetId: 'emergency_fund',
            name: 'Emergency Fund',
            bucketType: ZeroBaseBucketType.goalSavings,
            allocatedAmount: 1000000.0,
          ),
        ],
        createdAt: now,
        updatedAt: now,
      );

      // Remaining unallocated is 2.000.000
      expect(unallocatedPlan.unallocatedCash, 2000000.0);
      expect(unallocatedPlan.isZeroBaseAchieved, isFalse);

      // Sweep remainder into goal
      final sweptPlan = service.sweepRemainderToTarget(
        plan: unallocatedPlan,
        targetId: 'emergency_fund',
      );

      expect(sweptPlan.unallocatedCash, 0.0);
      expect(sweptPlan.isZeroBaseAchieved, isTrue);
      final goalItem = sweptPlan.allocations.firstWhere((a) => a.targetId == 'emergency_fund');
      expect(goalItem.allocatedAmount, 3000000.0); // 1.000.000 + 2.000.000
    });

    test('autoScaleDiscretionaryToZero scales down variable envelopes on deficit', () {
      final now = DateTime.now();
      final deficitPlan = ZeroBaseBudgetPlan(
        id: 'scale_test',
        monthKey: '2026-10',
        declaredIncome: 10000000.0,
        allocations: const [
          ZeroBaseAllocationItem(
            id: 'fixed_1',
            targetId: 'rent',
            name: 'Rent',
            bucketType: ZeroBaseBucketType.fixedBill,
            allocatedAmount: 4000000.0,
          ),
          ZeroBaseAllocationItem(
            id: 'var_1',
            targetId: 'food',
            name: 'Food',
            bucketType: ZeroBaseBucketType.categoryExpense,
            allocatedAmount: 5000000.0,
          ),
          ZeroBaseAllocationItem(
            id: 'var_2',
            targetId: 'shopping',
            name: 'Shopping',
            bucketType: ZeroBaseBucketType.categoryExpense,
            allocatedAmount: 3000000.0,
          ),
        ],
        createdAt: now,
        updatedAt: now,
      );

      // Over-budget by 2.000.000
      expect(deficitPlan.unallocatedCash, -2000000.0);

      final trimmedPlan = service.autoScaleDiscretionaryToZero(plan: deficitPlan);

      expect(trimmedPlan.unallocatedCash.abs(), lessThan(1.0));
      expect(trimmedPlan.isZeroBaseAchieved, isTrue);
      expect(trimmedPlan.totalAllocated, 10000000.0);
    });

    test('applyRatioPreset balances plan across 50/30/20 proportions', () {
      final now = DateTime.now();
      final basePlan = ZeroBaseBudgetPlan(
        id: 'preset_test',
        monthKey: '2026-10',
        declaredIncome: 10000000.0,
        allocations: const [
          ZeroBaseAllocationItem(
            id: '1',
            targetId: 'rent',
            name: 'Rent',
            bucketType: ZeroBaseBucketType.fixedBill,
            allocatedAmount: 2000000.0,
          ),
          ZeroBaseAllocationItem(
            id: '2',
            targetId: 'food',
            name: 'Food',
            bucketType: ZeroBaseBucketType.categoryExpense,
            allocatedAmount: 2000000.0,
          ),
          ZeroBaseAllocationItem(
            id: '3',
            targetId: 'emergency_fund',
            name: 'Emergency Fund',
            bucketType: ZeroBaseBucketType.goalSavings,
            allocatedAmount: 1000000.0,
          ),
        ],
        createdAt: now,
        updatedAt: now,
      );

      final ratioPlan = service.applyRatioPreset(
        plan: basePlan,
        preset: ZeroBaseRatioPreset.rule50_30_20,
      );

      expect(ratioPlan.isZeroBaseAchieved, isTrue);
      expect(ratioPlan.totalFixedBills, closeTo(5000000.0, 1.0));
      expect(ratioPlan.totalCategoryExpenses, closeTo(3000000.0, 1.0));
      expect(ratioPlan.totalGoalSavings, closeTo(2000000.0, 1.0));
    });

    test('savePlan, loadPlan, and deletePlan persist plans across storage', () async {
      final now = DateTime.now();
      final plan = ZeroBaseBudgetPlan(
        id: 'persisted_plan',
        monthKey: '2026-11',
        declaredIncome: 8000000.0,
        allocations: const [
          ZeroBaseAllocationItem(
            id: '1',
            targetId: 'food',
            name: 'Food',
            bucketType: ZeroBaseBucketType.categoryExpense,
            allocatedAmount: 8000000.0,
          ),
        ],
        createdAt: now,
        updatedAt: now,
      );

      await service.savePlan(plan);

      final loaded = await service.loadPlan('2026-11');
      expect(loaded, isNotNull);
      expect(loaded!.monthKey, '2026-11');
      expect(loaded.declaredIncome, 8000000.0);

      final months = await service.getSavedPlanMonths();
      expect(months.contains('2026-11'), isTrue);

      await service.deletePlan('2026-11');
      final afterDelete = await service.loadPlan('2026-11');
      expect(afterDelete, isNull);
    });

    test('applyPlanToSystem commits category limits into CategoryBudgetService', () async {
      final budgetService = CategoryBudgetService();
      final testService = ZeroBaseBudgetService(categoryBudgetService: budgetService);

      final now = DateTime.now();
      final plan = ZeroBaseBudgetPlan(
        id: 'applied_plan',
        monthKey: '2026-10',
        declaredIncome: 5000000.0,
        allocations: const [
          ZeroBaseAllocationItem(
            id: '1',
            targetId: 'food',
            name: 'Food',
            bucketType: ZeroBaseBucketType.categoryExpense,
            allocatedAmount: 3000000.0,
          ),
          ZeroBaseAllocationItem(
            id: '2',
            targetId: 'transport',
            name: 'Transport',
            bucketType: ZeroBaseBucketType.categoryExpense,
            allocatedAmount: 2000000.0,
          ),
        ],
        createdAt: now,
        updatedAt: now,
      );

      await testService.applyPlanToSystem(plan);

      final foodBudget = await budgetService.getBudgetForCategory('food');
      expect(foodBudget, isNotNull);
      expect(foodBudget!.monthlyLimit, 3000000.0);

      final transportBudget = await budgetService.getBudgetForCategory('transport');
      expect(transportBudget, isNotNull);
      expect(transportBudget!.monthlyLimit, 2000000.0);

      final savedPlan = await testService.loadPlan('2026-10');
      expect(savedPlan!.isApplied, isTrue);
    });
  });

  group('Zero-Base Budget Widgets Mount Tests', () {
    testWidgets('ZeroBaseBudgetCard mounts and displays status', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ZeroBaseBudgetCard(
              selectedMonth: DateTime(2026, 10, 1),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.textContaining('Zero-Base Budget'), findsOneWidget);
      expect(find.byIcon(Icons.auto_awesome_mosaic_rounded), findsOneWidget);
    });

    testWidgets('ZeroBaseBudgetWizardScreen mounts and renders balancing HUD', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ZeroBaseBudgetWizardScreen(
            initialMonthKey: '2026-10',
            initialIncome: 10000000.0,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Zero-Base Budget Wizard'), findsOneWidget);
      expect(find.text('Declared Net Income'), findsOneWidget);
      expect(find.text('Step 1: Declare Monthly Income'), findsOneWidget);

      // Verify Next Step button and tap
      final nextBtn = find.text('Next Step');
      expect(nextBtn, findsOneWidget);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(find.text('Fixed Obligations & Bills'), findsOneWidget);
    });
  });
}
