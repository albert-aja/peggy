import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/presentation/widgets/context_aware_empty_state.dart';

void main() {
  group('ContextAwareEmptyState Widget Tests', () {
    testWidgets('renders newPocket preset with Record First Expense 1-tap button', (tester) async {
      bool recordExpenseTapped = false;
      bool recordIncomeTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ContextAwareEmptyState.newPocket(
              pocketName: 'Emergency Fund',
              onRecordExpense: () {
                recordExpenseTapped = true;
              },
              onAddIncome: () {
                recordIncomeTapped = true;
              },
            ),
          ),
        ),
      );

      // Verify header, badge and descriptive text
      expect(find.text('Record First Expense'), findsNWidgets(2)); // Title and Button label
      expect(find.text('Newly Declared Pocket'), findsOneWidget);
      expect(find.textContaining('Emergency Fund'), findsOneWidget);
      expect(find.text('Record Initial Inflow'), findsOneWidget);

      // Tap 1-tap resolution button
      final primaryBtn = find.byKey(const ValueKey('empty_record_first_expense_button'));
      expect(primaryBtn, findsOneWidget);
      await tester.tap(primaryBtn);
      await tester.pumpAndSettle();
      expect(recordExpenseTapped, isTrue);

      // Tap secondary action button
      final secondaryBtn = find.byKey(const ValueKey('empty_record_inflow_button'));
      expect(secondaryBtn, findsOneWidget);
      await tester.tap(secondaryBtn);
      await tester.pumpAndSettle();
      expect(recordIncomeTapped, isTrue);
    });

    testWidgets('renders noFilterResults preset with Clear Active Filters 1-tap button', (tester) async {
      bool clearFiltersTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ContextAwareEmptyState.noFilterResults(
              activeFilterCount: 3,
              onClearFilters: () {
                clearFiltersTapped = true;
              },
            ),
          ),
        ),
      );

      // Verify title, badge, and subtitle
      expect(find.text('Clear Active Filters'), findsNWidgets(2)); // Title and Button label
      expect(find.text('3 Filters Active'), findsOneWidget);
      expect(find.textContaining('3 active filters'), findsOneWidget);

      // Tap 1-tap resolution button
      final clearBtn = find.byKey(const ValueKey('empty_clear_active_filters_button'));
      expect(clearBtn, findsOneWidget);
      await tester.tap(clearBtn);
      await tester.pumpAndSettle();
      expect(clearFiltersTapped, isTrue);
    });

    testWidgets('renders inactiveCalendar preset with Expand Date Horizon 1-tap button', (tester) async {
      bool expandHorizonTapped = false;
      bool planObligationTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ContextAwareEmptyState.inactiveCalendar(
              eventTypeLabel: 'obligations',
              dateDescription: 'Nov 15, 2026',
              onExpandHorizon: () {
                expandHorizonTapped = true;
              },
              onPlanEvent: () {
                planObligationTapped = true;
              },
            ),
          ),
        ),
      );

      // Verify title, badge, and subtitle
      expect(find.text('Expand Date Horizon'), findsNWidgets(2)); // Title and Button label
      expect(find.text('Inactive Date Horizon'), findsOneWidget);
      expect(find.textContaining('Nov 15, 2026'), findsOneWidget);
      expect(find.text('Plan obligations'), findsOneWidget);

      // Tap 1-tap resolution button
      final expandBtn = find.byKey(const ValueKey('empty_expand_date_horizon_button'));
      expect(expandBtn, findsOneWidget);
      await tester.tap(expandBtn);
      await tester.pumpAndSettle();
      expect(expandHorizonTapped, isTrue);

      // Tap secondary action button
      final planBtn = find.byKey(const ValueKey('empty_plan_event_button'));
      expect(planBtn, findsOneWidget);
      await tester.tap(planBtn);
      await tester.pumpAndSettle();
      expect(planObligationTapped, isTrue);
    });
  });
}
