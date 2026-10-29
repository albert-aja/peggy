import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/domain/models/future_projection.dart';
import 'package:peggy/domain/services/future_balance_projection_service.dart';
import 'package:peggy/data/models/recurring_transaction.dart';
import 'package:peggy/domain/services/future_planner_data_service.dart';

void main() {
  late FutureBalanceProjectionService service;

  setUp(() => service = FutureBalanceProjectionService());

  test(
    'projects dated obligations and ignores events outside selected window',
    () {
      final result = service.calculate(
        startDate: DateTime(2026, 10, 1),
        targetDate: DateTime(2026, 10, 31),
        startingBalance: 10000000,
        events: [
          FinancialProjectionEvent(
            id: 'salary',
            title: 'Salary',
            date: DateTime(2026, 10, 25),
            amount: 5000000,
            kind: ProjectionEventKind.obligation,
          ),
          FinancialProjectionEvent(
            id: 'bill',
            title: 'Rent',
            date: DateTime(2026, 10, 10),
            amount: -3000000,
            kind: ProjectionEventKind.obligation,
          ),
          FinancialProjectionEvent(
            id: 'past',
            title: 'Past',
            date: DateTime(2026, 9, 30),
            amount: -9000000,
            kind: ProjectionEventKind.obligation,
          ),
        ],
      );

      expect(result.expectedBalance, 12000000);
      expect(result.expectedInflows, 5000000);
      expect(result.expectedOutflows, 3000000);
      expect(result.events.map((event) => event.id), ['bill', 'salary']);
    },
  );

  test(
    'uncertain income affects expected balance but not certain affordability',
    () {
      final result = service.calculate(
        startDate: DateTime(2026, 10, 1),
        targetDate: DateTime(2026, 10, 31),
        startingBalance: 3000000,
        reserve: 2000000,
        events: [
          FinancialProjectionEvent(
            id: 'salary',
            title: 'Possible salary',
            date: DateTime(2026, 10, 15),
            amount: 5000000,
            kind: ProjectionEventKind.obligation,
            uncertain: true,
          ),
        ],
      );

      expect(result.assessPurchase(1000000), AffordabilityStatus.affordable);
      expect(
        result.assessPurchase(4000000),
        AffordabilityStatus.dependsOnExpectedIncome,
      );
      expect(result.assessPurchase(7000000), AffordabilityStatus.notAffordable);
    },
  );

  test('same-day events apply outflows before inflows', () {
    final result = service.calculate(
      startDate: DateTime(2026, 10, 1),
      targetDate: DateTime(2026, 10, 1),
      startingBalance: 100,
      events: [
        FinancialProjectionEvent(
          id: 'salary',
          title: 'Salary',
          date: DateTime(2026, 10, 1),
          amount: 500,
          kind: ProjectionEventKind.obligation,
        ),
        FinancialProjectionEvent(
          id: 'bill',
          title: 'Bill',
          date: DateTime(2026, 10, 1),
          amount: -200,
          kind: ProjectionEventKind.obligation,
        ),
      ],
    );

    expect(result.expectedBalance, 400);
    expect(result.timeline.last.expectedBalance, 400);
  });

  test('rejects target dates before start date', () {
    expect(
      () => service.calculate(
        startDate: DateTime(2026, 10, 2),
        targetDate: DateTime(2026, 10, 1),
        startingBalance: 0,
        events: const [],
      ),
      throwsArgumentError,
    );
  });

  test(
    'illustrative sample data cannot produce personalized affordability',
    () {
      final result = service.calculate(
        startDate: DateTime(2026, 10, 1),
        targetDate: DateTime(2026, 10, 31),
        startingBalance: 10000000,
        events: const [],
        dataQuality: ProjectionDataQuality.illustrative,
      );

      expect(
        result.assessPurchase(1000000),
        AffordabilityStatus.insufficientData,
      );
    },
  );

  test('expands monthly recurring rule on its scheduled dates', () {
    final rule = RecurringTransaction(
      id: 'rent',
      title: 'Rent',
      amount: 2500000,
      type: 'expense',
      category: 'housing',
      frequency: RecurringFrequency.monthly,
      startDate: DateTime(2026, 9, 15),
      nextExecutionDate: DateTime(2026, 10, 15),
    );

    final events = FuturePlannerDataService.expandRecurringRule(
      rule,
      DateTime(2026, 10, 1),
      DateTime(2026, 12, 31),
    );

    expect(events.map((event) => event.date), [
      DateTime(2026, 10, 15),
      DateTime(2026, 11, 15),
      DateTime(2026, 12, 15),
    ]);
    expect(events.map((event) => event.amount), [-2500000, -2500000, -2500000]);
  });

  test('keeps one overdue recurring commitment due at projection start', () {
    final rule = RecurringTransaction(
      id: 'overdue-rent',
      title: 'Overdue rent',
      amount: 2500000,
      type: 'expense',
      category: 'housing',
      frequency: RecurringFrequency.monthly,
      startDate: DateTime(2026, 9, 1),
      nextExecutionDate: DateTime(2026, 10, 1),
    );

    final events = FuturePlannerDataService.expandRecurringRule(
      rule,
      DateTime(2026, 10, 29),
      DateTime(2026, 11, 30),
    );

    expect(events.map((event) => event.date), [
      DateTime(2026, 10, 29),
      DateTime(2026, 11, 1),
    ]);
  });
}
