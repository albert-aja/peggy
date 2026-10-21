import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/cash_flow_summary.dart';
import 'package:peggy/data/models/financial_obligation.dart';

void main() {
  group('CashFlowSummary Model', () {
    test('computes net projected change and ending balance correctly', () {
      final summary = CashFlowSummary(
        periodMonth: DateTime(2026, 10, 1),
        currentLiquidBalance: 5000000.0,
        expectedInflows: 15000000.0,  // e.g. Salary
        expectedOutflows: 8500000.0,   // e.g. Bills & CC
        fulfilledInflows: 0.0,
        fulfilledOutflows: 0.0,
        netProjectedCashFlow: 6500000.0,
        projectedEndingBalance: 11500000.0,
        safeToSpend: 2000000.0,
        cashCrunchAlerts: const [],
      );

      expect(summary.currentLiquidBalance, 5000000.0);
      expect(summary.expectedInflows, 15000000.0);
      expect(summary.expectedOutflows, 8500000.0);
      expect(summary.netProjectedCashFlow, 6500000.0);
      expect(summary.projectedEndingBalance, 11500000.0);
      expect(summary.safeToSpend, 2000000.0);
      expect(summary.hasCashCrunch, false);
      expect(summary.mostUrgentAlert, isNull);
    });

    test('detects cash crunch when deficit occurs before payday', () {
      final alert = CashCrunchAlert(
        date: DateTime(2026, 10, 20),
        obligationTitle: 'Credit Card Statement',
        obligationAmount: 3500000.0,
        projectedBalanceAtDate: -1500000.0,
        shortfallAmount: 1500000.0,
        message: 'On Oct 20, Credit Card Statement will cause a cash deficit of Rp 1,500,000.',
        recommendedAction: 'Adjust non-critical spending before payday.',
      );

      final summary = CashFlowSummary(
        periodMonth: DateTime(2026, 10, 1),
        currentLiquidBalance: 2000000.0,
        expectedInflows: 12000000.0,
        expectedOutflows: 5000000.0,
        netProjectedCashFlow: 7000000.0,
        projectedEndingBalance: 9000000.0,
        safeToSpend: 0.0,
        cashCrunchAlerts: [alert],
      );

      expect(summary.hasCashCrunch, true);
      expect(summary.mostUrgentAlert, isNotNull);
      expect(summary.mostUrgentAlert!.shortfallAmount, 1500000.0);
      expect(summary.mostUrgentAlert!.obligationTitle, 'Credit Card Statement');
    });
  });

  group('Cash Crunch Detection Logic', () {
    test('simulates timeline to flag liquidity shortfall before income arrives', () {
      // Scenario:
      // Today: Oct 18
      // Liquid Balance: Rp 2,000,000
      // Oct 20: Credit Card Due Rp 3,500,000 (Outflow) -> dips to -Rp 1,500,000!
      // Oct 25: Salary Rp 15,000,000 (Inflow) -> recovers to +Rp 13,500,000.

      const initialBalance = 2000000.0;
      final now = DateTime.now();

      final ob1 = FinancialObligation(
        id: '1',
        userId: 'u',
        title: 'BCA Credit Card Due',
        type: ObligationType.creditCardDue,
        direction: ObligationDirection.outflow,
        amount: 3500000.0,
        dueDate: '2026-10-20',
        createdAt: now,
        updatedAt: now,
      );

      final ob2 = FinancialObligation(
        id: '2',
        userId: 'u',
        title: 'Tech Corp Payroll Salary',
        type: ObligationType.salary,
        direction: ObligationDirection.inflow,
        amount: 15000000.0,
        dueDate: '2026-10-25',
        createdAt: now,
        updatedAt: now,
      );

      final obligations = [ob1, ob2];

      // Simulate day by day
      double running = initialBalance;
      final alerts = <CashCrunchAlert>[];

      for (final ob in obligations) {
        if (ob.isInflow) {
          running += ob.amount;
        } else {
          running -= ob.amount;
          if (running < 0) {
            alerts.add(
              CashCrunchAlert(
                date: ob.date,
                obligationTitle: ob.title,
                obligationAmount: ob.amount,
                projectedBalanceAtDate: running,
                shortfallAmount: -running,
                message: 'Deficit on ${ob.title}',
                recommendedAction: 'Transfer funds',
              ),
            );
          }
        }
      }

      expect(alerts.length, 1);
      expect(alerts.first.shortfallAmount, 1500000.0);
      expect(alerts.first.obligationTitle, 'BCA Credit Card Due');
      // Ending balance is positive (Rp 13,500,000)
      expect(running, 13500000.0);
    });
  });
}
