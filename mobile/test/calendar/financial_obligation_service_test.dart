import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_financial_obligation_repository.dart';
import 'package:peggy/data/models/calendar_activity.dart';
import 'package:peggy/data/models/financial_obligation.dart';
import 'package:peggy/domain/services/financial_obligation_service.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('FinancialObligationService Integration Tests', () {
    late AppDatabase appDatabase;
    late LocalFinancialObligationRepository repository;
    late FinancialObligationService service;

    setUp(() async {
      appDatabase = AppDatabase();
      await appDatabase.initInMemory();
      repository = LocalFinancialObligationRepository(appDatabase: appDatabase);
      service = FinancialObligationService(repository: repository);
      service.setExplicitUserId('test-user-1');
    });

    tearDown(() async {
      await appDatabase.close();
    });

    test('bill lifecycle exclusions reach cashflow, calendar markers and fulfillment', () async {
      final date = DateTime(2026, 10, 20);
      final ob = await service.createObligation(title: 'Paused internet',
        type: ObligationType.subscription, direction: ObligationDirection.outflow,
        amount: 100, dueDate: date);
      await repository.updateObligation(ob.copyWith(status: ObligationStatus.paused));
      expect(await service.getActiveDatesForMonth(DateTime(2026, 10)), isEmpty);
      await expectLater(service.fulfillObligation(obligationId: ob.id, pocketId: 1), throwsStateError);
      await expectLater(service.snoozeObligation(ob.id, DateTime(2026, 11)), throwsStateError);
      await expectLater(service.unsnoozeObligation(ob.id), throwsStateError);
      expect((await repository.getObligationById(ob.id))!.status, ObligationStatus.paused);
      expect(await (await appDatabase.database).query('local_transactions'), isEmpty);
    });

    test('calendar-created monthly bills use original month-end anchor', () async {
      await service.createObligation(title: 'Month-end subscription',
        type: ObligationType.subscription, direction: ObligationDirection.outflow,
        amount: 100, dueDate: DateTime(2026, 1, 31),
        recurrenceRule: const RecurrenceRule(freq: RecurrenceFreq.monthly, count: 3));
      expect((await service.getAllObligations()).map((ob) => ob.dueDate),
        ['2026-01-31', '2026-02-28', '2026-03-31']);
    });

    test('creates single obligation without touching transactions or pocket balances', () async {
      final ob = await service.createObligation(
        title: 'PLN Electricity Token',
        type: ObligationType.recurringBill,
        direction: ObligationDirection.outflow,
        amount: 500000.0,
        dueDate: DateTime(2026, 10, 20),
        pocketId: 1,
        pocketName: 'Main Wallet',
        category: 'utilities',
        institutionName: 'PLN',
        isEstimated: true,
      );

      expect(ob.id, isNotEmpty);
      expect(ob.title, 'PLN Electricity Token');
      expect(ob.amount, 500000.0);
      expect(ob.isOutflow, true);
      expect(ob.status, ObligationStatus.pending);

      // Verify stored in SQLite repository
      final stored = await repository.getObligationById(ob.id);
      expect(stored, isNotNull);
      expect(stored!.title, 'PLN Electricity Token');
      expect(stored.amount, 500000.0);
      expect(stored.status, ObligationStatus.pending);

      // Verify it is completely isolated: no transaction exists
      expect(stored.linkedTransactionId, isNull);
      expect(stored.isFulfilled, false);
    });

    test('pre-generates recurring series occurrences up to count', () async {
      const rule = RecurrenceRule(
        freq: RecurrenceFreq.monthly,
        interval: 1,
        count: 6,
      );

      final primary = await service.createObligation(
        title: 'Netflix Subscription',
        type: ObligationType.subscription,
        direction: ObligationDirection.outflow,
        amount: 186000.0,
        dueDate: DateTime(2026, 10, 15),
        recurrenceRule: rule,
      );

      expect(primary.seriesId, isNotNull);

      // Fetch all stored obligations for the user
      final all = await service.getAllObligations();
      expect(all.length, 6);

      // Verify sequence of due dates (Oct, Nov, Dec, Jan, Feb, Mar)
      expect(all[0].dueDate, '2026-10-15');
      expect(all[1].dueDate, '2026-11-15');
      expect(all[2].dueDate, '2026-12-15');
      expect(all[3].dueDate, '2027-01-15');
      expect(all[4].dueDate, '2027-02-15');
      expect(all[5].dueDate, '2027-03-15');
    });

    test('can skip an individual obligation cycle', () async {
      final ob = await service.createObligation(
        title: 'Gym Membership',
        type: ObligationType.subscription,
        amount: 450000.0,
        dueDate: DateTime(2026, 10, 22),
      );

      await service.skipObligation(ob.id);

      final updated = await repository.getObligationById(ob.id);
      expect(updated, isNotNull);
      expect(updated!.status, ObligationStatus.skipped);
      expect(updated.isSkipped, true);
    });

    test('snoozeObligation postpones single occurrence without corrupting recurring series', () async {
      const rule = RecurrenceRule(freq: RecurrenceFreq.monthly, count: 3);

      final primary = await service.createObligation(
        title: 'Spotify Family',
        type: ObligationType.subscription,
        amount: 86900.0,
        dueDate: DateTime(2026, 10, 10),
        recurrenceRule: rule,
      );

      // Fetch occurrences
      var all = await service.getAllObligations();
      expect(all.length, 3);
      expect(all[0].dueDate, '2026-10-10');
      expect(all[1].dueDate, '2026-11-10');
      expect(all[2].dueDate, '2026-12-10');

      // Snooze the first occurrence by 5 days
      final snoozed = await service.snoozeObligation(
        primary.id,
        DateTime(2026, 10, 15),
      );

      expect(snoozed.dueDate, '2026-10-15');
      expect(snoozed.originalDueDate, '2026-10-10');
      expect(snoozed.isSnoozed, isTrue);
      expect(snoozed.status, ObligationStatus.snoozed);

      // Verify that occurrences 2 and 3 remain untouched!
      all = await service.getAllObligations();
      expect(all[0].dueDate, '2026-10-15');
      expect(all[1].dueDate, '2026-11-10'); // Untouched
      expect(all[1].status, ObligationStatus.pending);
      expect(all[2].dueDate, '2026-12-10'); // Untouched
      expect(all[2].status, ObligationStatus.pending);

      // Unsnooze and verify restoration
      final unsnoozed = await service.unsnoozeObligation(primary.id);
      expect(unsnoozed.dueDate, '2026-10-10');
      expect(unsnoozed.originalDueDate, isNull);
      expect(unsnoozed.status, ObligationStatus.pending);
      expect(unsnoozed.isSnoozed, isFalse);
    });

    test('skipping an occurrence in a recurring series preserves other occurrences', () async {
      const rule = RecurrenceRule(freq: RecurrenceFreq.monthly, count: 3);

      final primary = await service.createObligation(
        title: 'Netflix Plan',
        type: ObligationType.subscription,
        amount: 186000.0,
        dueDate: DateTime(2026, 10, 1),
        recurrenceRule: rule,
      );

      var all = await service.getAllObligations();
      expect(all.length, 3);

      // Skip second occurrence (November)
      final secondId = all[1].id;
      await service.skipObligation(secondId);

      all = await service.getAllObligations();
      expect(all[0].status, ObligationStatus.pending);
      expect(all[1].status, ObligationStatus.skipped);
      expect(all[1].isSkipped, isTrue);
      expect(all[2].status, ObligationStatus.pending);
    });

    test('can delete an obligation or an entire series', () async {
      const rule = RecurrenceRule(freq: RecurrenceFreq.monthly, count: 4);

      final ob = await service.createObligation(
        title: 'Internet Indihome',
        type: ObligationType.recurringBill,
        amount: 385000.0,
        dueDate: DateTime(2026, 10, 20),
        recurrenceRule: rule,
      );

      expect(ob.seriesId, isNotNull);
      var all = await service.getAllObligations();
      expect(all.length, 4);

      // Delete the entire series
      await service.deleteObligation(ob.id, deleteSeries: true);

      all = await service.getAllObligations();
      expect(all, isEmpty);
    });

    test('calculates active date markers for monthly calendar grid', () async {
      await service.createObligation(
        title: 'Bill 1',
        type: ObligationType.recurringBill,
        amount: 100000.0,
        dueDate: DateTime(2026, 10, 5),
      );

      await service.createObligation(
        title: 'Salary 1',
        type: ObligationType.salary,
        amount: 10000000.0,
        dueDate: DateTime(2026, 10, 25),
      );

      final activeDates = await service.getActiveDatesForMonth(DateTime(2026, 10, 1));
      expect(activeDates, contains('2026-10-05'));
      expect(activeDates, contains('2026-10-25'));
      expect(activeDates.contains('2026-10-10'), false);
    });

    test('fulfillObligation creates real transaction and updates obligation to fulfilled', () async {
      final ob = await service.createObligation(
        title: 'BCA Deposito Maturity',
        type: ObligationType.depositMaturity,
        direction: ObligationDirection.inflow,
        amount: 25000000.0,
        dueDate: DateTime(2026, 10, 28),
        pocketId: 2,
        pocketName: 'BCA Account',
      );

      expect(ob.status, ObligationStatus.pending);
      expect(ob.linkedTransactionId, isNull);

      final tx = await service.fulfillObligation(
        obligationId: ob.id,
        pocketId: 2,
        actualAmount: 25000000.0,
        notes: 'Maturity principal returned',
      );

      expect(tx.id, isNotEmpty);
      expect(tx.title, 'BCA Deposito Maturity');
      expect(tx.amount, 25000000.0);
      expect(tx.isIncome, true);

      // Verify obligation was updated in database
      final stored = await repository.getObligationById(ob.id);
      expect(stored, isNotNull);
      expect(stored!.status, ObligationStatus.fulfilled);
      expect(stored.isFulfilled, true);
      expect(stored.linkedTransactionId, tx.id);
      expect(stored.fulfilledAt, isNotNull);
    });
  });
}
