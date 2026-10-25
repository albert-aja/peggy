import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/calendar_activity.dart';
import 'package:peggy/data/models/financial_obligation.dart';

void main() {
  group('ObligationType', () {
    test('values and label mapping', () {
      expect(ObligationType.recurringBill.value, 'recurring_bill');
      expect(ObligationType.subscription.value, 'subscription');
      expect(ObligationType.salary.value, 'salary');
      expect(ObligationType.creditCardDue.value, 'credit_card_due');
      expect(ObligationType.depositMaturity.value, 'deposit_maturity');

      expect(ObligationType.recurringBill.label, 'Recurring Bill');
      expect(ObligationType.salary.label, 'Expected Salary');
      expect(ObligationType.creditCardDue.label, 'Credit Card Due');
      expect(ObligationType.depositMaturity.label, 'Deposit Maturity');
    });

    test('default cashflow direction', () {
      expect(ObligationType.salary.defaultDirection, ObligationDirection.inflow);
      expect(ObligationType.depositMaturity.defaultDirection, ObligationDirection.inflow);
      expect(ObligationType.recurringBill.defaultDirection, ObligationDirection.outflow);
      expect(ObligationType.subscription.defaultDirection, ObligationDirection.outflow);
      expect(ObligationType.creditCardDue.defaultDirection, ObligationDirection.outflow);
    });

    test('fromString parsing handles variants', () {
      expect(ObligationTypeX.fromString('bill'), ObligationType.recurringBill);
      expect(ObligationTypeX.fromString('recurring_bill'), ObligationType.recurringBill);
      expect(ObligationTypeX.fromString('subscription'), ObligationType.subscription);
      expect(ObligationTypeX.fromString('salary'), ObligationType.salary);
      expect(ObligationTypeX.fromString('income'), ObligationType.salary);
      expect(ObligationTypeX.fromString('credit_card_due'), ObligationType.creditCardDue);
      expect(ObligationTypeX.fromString('credit_card'), ObligationType.creditCardDue);
      expect(ObligationTypeX.fromString('deposit_maturity'), ObligationType.depositMaturity);
      expect(ObligationTypeX.fromString('deposit'), ObligationType.depositMaturity);
      expect(ObligationTypeX.fromString('other'), ObligationType.custom);
    });
  });

  group('ObligationStatus', () {
    test('status round-trip string parsing', () {
      expect(ObligationStatusX.fromString('pending'), ObligationStatus.pending);
      expect(ObligationStatusX.fromString('due_today'), ObligationStatus.dueToday);
      expect(ObligationStatusX.fromString('overdue'), ObligationStatus.overdue);
      expect(ObligationStatusX.fromString('fulfilled'), ObligationStatus.fulfilled);
      expect(ObligationStatusX.fromString('paid'), ObligationStatus.fulfilled);
      expect(ObligationStatusX.fromString('received'), ObligationStatus.fulfilled);
      expect(ObligationStatusX.fromString('skipped'), ObligationStatus.skipped);
      expect(ObligationStatusX.fromString('cancelled'), ObligationStatus.cancelled);
      expect(ObligationStatusX.fromString('snoozed'), ObligationStatus.snoozed);
    });
  });

  group('FinancialObligation Model', () {
    test('initializes correctly with required fields', () {
      final now = DateTime.now();
      final ob = FinancialObligation(
        id: 'ob-1',
        userId: 'u-123',
        title: 'PLN Electricity',
        type: ObligationType.recurringBill,
        direction: ObligationDirection.outflow,
        amount: 550000.0,
        dueDate: '2026-10-20',
        createdAt: now,
        updatedAt: now,
      );

      expect(ob.id, 'ob-1');
      expect(ob.title, 'PLN Electricity');
      expect(ob.amount, 550000.0);
      expect(ob.isInflow, false);
      expect(ob.isOutflow, true);
      expect(ob.signedAmount, -550000.0);
      expect(ob.date, DateTime(2026, 10, 20));
      expect(ob.isFulfilled, false);
      expect(ob.status, ObligationStatus.pending);
    });

    test('evaluates overdue and dueToday dates correctly', () {
      final now = DateTime.now();
      final obPast = FinancialObligation(
        id: 'ob-past',
        userId: 'u-1',
        title: 'Overdue Wifi',
        type: ObligationType.recurringBill,
        direction: ObligationDirection.outflow,
        amount: 350000.0,
        dueDate: '2026-10-10',
        createdAt: now,
        updatedAt: now,
      );

      final targetDate = DateTime(2026, 10, 18);
      expect(obPast.isOverdueAt(targetDate), true);
      expect(obPast.isDueOn(targetDate), false);

      final obToday = obPast.copyWith(dueDate: '2026-10-18');
      expect(obToday.isOverdueAt(targetDate), false);
      expect(obToday.isDueOn(targetDate), true);
    });

    test('to-and-from SQLite map round-trip', () {
      final now = DateTime.parse('2026-10-18T10:00:00.000Z');
      const rule = RecurrenceRule(freq: RecurrenceFreq.monthly, interval: 1);

      final original = FinancialObligation(
        id: 'ob-rt',
        userId: 'user-77',
        title: 'BCA Visa Due Date',
        type: ObligationType.creditCardDue,
        direction: ObligationDirection.outflow,
        amount: 3250000.0,
        dueDate: '2026-10-25',
        dueTime: '17:00',
        pocketId: 2,
        pocketName: 'BCA Account',
        category: 'financial',
        institutionName: 'Bank Central Asia',
        isEstimated: true,
        recurrenceRule: rule,
        seriesId: 'series-cc-1',
        seriesPosition: 2,
        isSeriesException: false,
        status: ObligationStatus.pending,
        reminderDaysBefore: 3,
        notes: 'Pay full statement balance',
        createdAt: now,
        updatedAt: now,
      );

      final map = original.toMap();
      final restored = FinancialObligation.fromMap(map);

      expect(restored.id, original.id);
      expect(restored.userId, original.userId);
      expect(restored.title, original.title);
      expect(restored.type, ObligationType.creditCardDue);
      expect(restored.direction, ObligationDirection.outflow);
      expect(restored.amount, 3250000.0);
      expect(restored.dueDate, '2026-10-25');
      expect(restored.dueTime, '17:00');
      expect(restored.pocketId, 2);
      expect(restored.pocketName, 'BCA Account');
      expect(restored.category, 'financial');
      expect(restored.institutionName, 'Bank Central Asia');
      expect(restored.isEstimated, true);
      expect(restored.recurrenceRule?.freq, RecurrenceFreq.monthly);
      expect(restored.seriesId, 'series-cc-1');
      expect(restored.seriesPosition, 2);
      expect(restored.reminderDaysBefore, 3);
      expect(restored.notes, 'Pay full statement balance');
    });

    test('copyWith updates specified fields only', () {
      final now = DateTime.now();
      final ob = FinancialObligation(
        id: 'ob-cp',
        userId: 'u-1',
        title: 'Old Title',
        type: ObligationType.subscription,
        direction: ObligationDirection.outflow,
        amount: 150000.0,
        dueDate: '2026-10-15',
        createdAt: now,
        updatedAt: now,
      );

      final updated = ob.copyWith(
        title: 'New Title',
        amount: 186000.0,
        status: ObligationStatus.fulfilled,
        linkedTransactionId: 'tx-999',
      );

      expect(updated.id, 'ob-cp');
      expect(updated.title, 'New Title');
      expect(updated.amount, 186000.0);
      expect(updated.status, ObligationStatus.fulfilled);
      expect(updated.linkedTransactionId, 'tx-999');
      expect(updated.isFulfilled, true);
    });
  });
}
