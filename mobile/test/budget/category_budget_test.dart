import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:peggy/data/models/category_budget.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/entities/category_budget_entity.dart';
import 'package:peggy/domain/services/category_budget_service.dart';
import 'package:peggy/domain/services/notification_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/budgets_goals_screen.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(
      envString: 'API_BASE_URL=http://localhost:8080\nSUPABASE_URL=http://localhost:54321\nSUPABASE_ANON_KEY=mock-key',
    );
  });

  group('CategoryBudget Model & Entity Calculations', () {
    test('CategoryBudget serialization preserves all fields', () {
      final now = DateTime(2026, 10, 1);
      final budget = CategoryBudget(
        categoryId: 'food',
        monthlyLimit: 3000000.0,
        rollover: true,
        warningThreshold: 0.85,
        updatedAt: now,
      );

      final json = budget.toJson();
      final restored = CategoryBudget.fromJson(json);

      expect(restored.categoryId, 'food');
      expect(restored.monthlyLimit, 3000000.0);
      expect(restored.rollover, isTrue);
      expect(restored.warningThreshold, 0.85);
      expect(restored.updatedAt.year, 2026);
    });

    test('CategoryBudgetReportItem status and pace calculations', () {
      // 1. On Track item
      final onTrackItem = CategoryBudgetReportItem(
        categoryId: 'transport',
        categoryName: 'Transportation',
        monthlyLimit: 1000000.0,
        actualSpent: 400000.0,
        totalDaysInMonth: 30,
        currentDayOfMonth: 15,
      );

      expect(onTrackItem.effectiveLimit, 1000000.0);
      expect(onTrackItem.remaining, 600000.0);
      expect(onTrackItem.overspent, 0.0);
      expect(onTrackItem.progressRatio, 0.40);
      expect(onTrackItem.status, BudgetStatus.onTrack);
      expect(onTrackItem.dailyBurnRate, 400000.0 / 15);
      expect(onTrackItem.daysUntilExhausted, 22);

      // 2. Warning item (>= 80%)
      final warningItem = CategoryBudgetReportItem(
        categoryId: 'entertainment',
        categoryName: 'Entertainment',
        monthlyLimit: 1000000.0,
        actualSpent: 850000.0,
        warningThreshold: 0.80,
        totalDaysInMonth: 30,
        currentDayOfMonth: 15,
      );

      expect(warningItem.status, BudgetStatus.warning);
      expect(warningItem.remaining, 150000.0);

      // 3. Exceeded item (> 100%)
      final exceededItem = CategoryBudgetReportItem(
        categoryId: 'food',
        categoryName: 'Food & Dining',
        monthlyLimit: 2000000.0,
        actualSpent: 2400000.0,
        rolloverAmount: 100000.0, // effective limit = 2.1M
        totalDaysInMonth: 30,
        currentDayOfMonth: 20,
      );

      expect(exceededItem.effectiveLimit, 2100000.0);
      expect(exceededItem.overspent, 300000.0);
      expect(exceededItem.remaining, 0.0);
      expect(exceededItem.status, BudgetStatus.exceeded);
    });

    test('CategoryBudgetSummaryReport aggregate totals', () {
      final item1 = CategoryBudgetReportItem(
        categoryId: 'food',
        categoryName: 'Food',
        monthlyLimit: 2000000.0,
        actualSpent: 2200000.0,
        totalDaysInMonth: 30,
        currentDayOfMonth: 20,
      );
      final item2 = CategoryBudgetReportItem(
        categoryId: 'transport',
        categoryName: 'Transport',
        monthlyLimit: 1000000.0,
        actualSpent: 500000.0,
        totalDaysInMonth: 30,
        currentDayOfMonth: 20,
      );

      final summary = CategoryBudgetSummaryReport(
        month: DateTime(2026, 10, 1),
        items: [item1, item2],
      );

      expect(summary.totalBudget, 3000000.0);
      expect(summary.totalSpent, 2700000.0);
      expect(summary.totalRemaining, 300000.0);
      expect(summary.totalOverspent, 200000.0);
      expect(summary.exceededCount, 1);
      expect(summary.onTrackCount, 1);
    });
  });

  group('CategoryBudgetService Logic & Reporting', () {
    late CategoryBudgetService budgetService;
    late TransactionService txService;
    late NotificationService notifService;

    setUp(() {
      txService = TransactionService();
      txService.clearAll();
      notifService = NotificationService();
      budgetService = CategoryBudgetService(
        txService: txService,
        notificationService: notifService,
      );
      budgetService.resetForTesting();
    });

    test('setBudget and removeBudget manage configuration correctly', () async {
      await budgetService.setBudget(
        categoryId: 'shopping',
        monthlyLimit: 1200000.0,
        rollover: true,
      );

      final retrieved = await budgetService.getBudgetForCategory('shopping');
      expect(retrieved, isNotNull);
      expect(retrieved!.monthlyLimit, 1200000.0);
      expect(retrieved.rollover, isTrue);

      await budgetService.removeBudget('shopping');
      final removed = await budgetService.getBudgetForCategory('shopping');
      expect(removed, isNull);
    });

    test('getBudgetReport computes actual spending and rollover accurately', () async {
      final now = DateTime(2026, 10, 15);
      final prevMonth = DateTime(2026, 9, 15);

      // Add previous month transaction to test rollover surplus
      // Food limit: 2,000,000. Prev spent: 1,500,000 -> Rollover = 500,000
      txService.addCachedTransactionForTesting(
        Transaction(
          id: 'prev-tx-1',
          title: 'Sept Groceries',
          amount: 1500000.0,
          type: TransactionType.expense,
          category: 'food',
          date: prevMonth,
        ),
      );

      // Current month transaction
      txService.addCachedTransactionForTesting(
        Transaction(
          id: 'curr-tx-1',
          title: 'Oct Supermarket',
          amount: 1800000.0,
          type: TransactionType.expense,
          category: 'food',
          date: now,
        ),
      );

      budgetService.addBudgetForTesting(
        CategoryBudget(
          categoryId: 'food',
          monthlyLimit: 2000000.0,
          rollover: true,
          updatedAt: now,
        ),
      );

      final report = await budgetService.getBudgetReport(month: now);
      final foodItem = report.items.firstWhere((i) => i.categoryId == 'food');

      expect(foodItem.monthlyLimit, 2000000.0);
      expect(foodItem.actualSpent, 1800000.0);
      expect(foodItem.rolloverAmount, 500000.0);
      expect(foodItem.effectiveLimit, 2500000.0);
      expect(foodItem.remaining, 700000.0);
      expect(foodItem.status, BudgetStatus.onTrack);
    });

    test('checkAndDispatchBudgetAlerts triggers in-app alerts on overbudget', () async {
      final now = DateTime(2026, 10, 15);
      txService.addCachedTransactionForTesting(
        Transaction(
          id: 'over-tx-1',
          title: 'Expensive Dinner',
          amount: 3200000.0,
          type: TransactionType.expense,
          category: 'food',
          date: now,
        ),
      );

      budgetService.addBudgetForTesting(
        CategoryBudget(
          categoryId: 'food',
          monthlyLimit: 2500000.0,
          updatedAt: now,
        ),
      );

      final alertsCount = await budgetService.checkAndDispatchBudgetAlerts(month: now);
      expect(alertsCount, 1);
      expect(notifService.localNotifications.isNotEmpty, isTrue);
      expect(notifService.localNotifications.first.title.contains('Budget Exceeded'), isTrue);
    });

    test('exportBudgetReportToCsv produces structured CSV with totals', () async {
      final now = DateTime(2026, 10, 15);
      budgetService.addBudgetForTesting(
        CategoryBudget(
          categoryId: 'transport',
          monthlyLimit: 800000.0,
          updatedAt: now,
        ),
      );

      final csv = await budgetService.exportBudgetReportToCsv(month: now);
      expect(csv.contains('Category,Monthly Limit,Rollover,Effective Limit,Actual Spent,Variance,Used %,Burn Rate/Day,Projected End,Status'), isTrue);
      expect(csv.contains('"Transportation",800000.00'), isTrue);
      expect(csv.contains('"TOTAL"'), isTrue);
    });
  });

  group('BudgetGoalScreen Widget Mount Tests', () {
    testWidgets('BudgetGoalScreen mounts and renders category budget tabs and UI', (tester) async {
      final themeProvider = ThemeProvider();

      await tester.pumpWidget(
        ChangeNotifierProvider<ThemeProvider>.value(
          value: themeProvider,
          child: const MaterialApp(
            home: BudgetGoalScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Budgets & Goals'), findsOneWidget);
      expect(find.text('Category Budgets'), findsOneWidget);
      expect(find.text('Savings Goals'), findsOneWidget);
      expect(find.byIcon(Icons.file_download_outlined), findsOneWidget);
      expect(find.byIcon(Icons.add_circle_outline), findsOneWidget);
    });
  });
}
