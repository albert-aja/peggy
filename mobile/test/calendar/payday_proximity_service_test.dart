import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/financial_obligation.dart';
import 'package:peggy/domain/services/payday_proximity_service.dart';

void main() {
  const service = PaydayProximityService();

  group('PaydayProximityService Unit Tests', () {
    test('computes celebration state when reference date is payday', () {
      final today = DateTime(2026, 10, 23); // Friday
      final customPayday = DateTime(2026, 10, 23);

      final result = service.computeProximity(
        referenceDate: today,
        customPaydayDate: customPayday,
      );

      expect(result.daysRemaining, 0);
      expect(result.isToday, isTrue);
      expect(result.isCashCrunchWindow, isFalse);
      expect(result.urgencyLevel, PaydayUrgencyLevel.celebration);
      expect(result.pillLabel, contains('Payday Today'));
      expect(result.shortPillLabel, contains('Today'));
    });

    test('computes cash crunch window when 1 to 3 days remaining', () {
      final today = DateTime(2026, 10, 20);
      final customPayday = DateTime(2026, 10, 23); // 3 days away

      final result = service.computeProximity(
        referenceDate: today,
        customPaydayDate: customPayday,
        safeToSpend: 300000.0,
      );

      expect(result.daysRemaining, 3);
      expect(result.isToday, isFalse);
      expect(result.isCashCrunchWindow, isTrue);
      expect(result.urgencyLevel, PaydayUrgencyLevel.cashCrunch);
      expect(result.pillLabel, contains('in 3 days'));
      expect(result.dailySafeRunRate, 100000.0);
      expect(result.formattedDailyRunRate, contains('100.000 / day'));
    });

    test('detects tomorrow state when 1 day remaining', () {
      final today = DateTime(2026, 10, 22);
      final customPayday = DateTime(2026, 10, 23);

      final result = service.computeProximity(
        referenceDate: today,
        customPaydayDate: customPayday,
      );

      expect(result.daysRemaining, 1);
      expect(result.isTomorrow, isTrue);
      expect(result.isCashCrunchWindow, isTrue);
      expect(result.pillLabel, contains('Tomorrow'));
    });

    test('shifts Sunday payday to preceding Friday for Indonesian payroll', () {
      // In October 2026: October 25 is Sunday.
      // Preceding Friday is October 23.
      final today = DateTime(2026, 10, 10);

      final result = service.computeProximity(
        referenceDate: today,
        defaultPaydayDay: 25,
        autoShiftWeekend: true,
      );

      expect(result.originalScheduledDate, DateTime(2026, 10, 25));
      expect(result.paydayDate, DateTime(2026, 10, 23));
      expect(result.isEarlyPayday, isTrue);
      expect(result.daysRemaining, 13);
      expect(result.pillLabel, contains('Early Payday'));
    });

    test('shifts Saturday payday to preceding Friday', () {
      // In July 2026: July 25 is Saturday.
      // Preceding Friday is July 24.
      final today = DateTime(2026, 7, 1);

      final result = service.computeProximity(
        referenceDate: today,
        defaultPaydayDay: 25,
        autoShiftWeekend: true,
      );

      expect(result.originalScheduledDate, DateTime(2026, 7, 25));
      expect(result.paydayDate, DateTime(2026, 7, 24));
      expect(result.isEarlyPayday, isTrue);
    });

    test('projects next month if today is past current month payday', () {
      // If today is Oct 26, 2026 (past Oct 23/25), next payday should be November 2026
      // In Nov 2026: Nov 25 is Wednesday (no weekend shift)
      final today = DateTime(2026, 10, 26);

      final result = service.computeProximity(
        referenceDate: today,
        defaultPaydayDay: 25,
      );

      expect(result.paydayDate, DateTime(2026, 11, 25));
      expect(result.daysRemaining, 30);
      expect(result.isEarlyPayday, isFalse);
    });

    test('prioritizes scheduled salary obligation over default 25th day', () {
      final today = DateTime(2026, 10, 10);
      final now = DateTime(2026, 10, 1);
      final salaryObligation = FinancialObligation(
        id: 'ob_sal_1',
        userId: 'user_1',
        title: 'Tech Corp Payroll',
        type: ObligationType.salary,
        direction: ObligationDirection.inflow,
        amount: 15000000.0,
        dueDate: '2026-10-20',
        category: 'salary',
        createdAt: now,
        updatedAt: now,
      );

      final otherObligation = FinancialObligation(
        id: 'ob_bill_1',
        userId: 'user_1',
        title: 'PLN Electricity',
        type: ObligationType.recurringBill,
        direction: ObligationDirection.outflow,
        amount: 350000.0,
        dueDate: '2026-10-15',
        category: 'utilities',
        createdAt: now,
        updatedAt: now,
      );

      final result = service.computeProximity(
        referenceDate: today,
        obligations: [otherObligation, salaryObligation],
        safeToSpend: 1000000.0,
      );

      expect(result.paydayDate, DateTime(2026, 10, 20));
      expect(result.daysRemaining, 10);
      expect(result.anticipatedSalaryAmount, 15000000.0);
      expect(result.obligationTitle, 'Tech Corp Payroll');
      expect(result.dailySafeRunRate, 100000.0);
    });
  });
}
