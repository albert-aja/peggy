import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_activity_repository.dart';
import 'package:peggy/data/models/calendar_activity.dart';
import 'package:peggy/domain/services/activity_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late AppDatabase appDatabase;
  late LocalActivityRepository repo;
  late ActivityService service;

  const testUser = 'user_test_123';
  const otherUser = 'user_other_456';

  setUp(() async {
    appDatabase = AppDatabase();
    await appDatabase.initInMemory();
    repo = LocalActivityRepository(appDatabase: appDatabase);
    service = ActivityService(repository: repo);
    service.setExplicitUserId(testUser);
  });

  tearDown(() async {
    await appDatabase.close();
  });

  group('ActivityService — Creation and Invariants', () {
    test('creates activity with only required fields', () async {
      final activity = await service.createActivity(
        title: 'Coffee Meetup',
        date: DateTime(2026, 10, 20),
      );

      expect(activity.id, isNotEmpty);
      expect(activity.title, 'Coffee Meetup');
      expect(activity.activityDate, '2026-10-20');
      expect(activity.activityTime, isNull);
      expect(activity.budget, isNull);
      expect(activity.status, ActivityStatus.upcoming);
      expect(activity.userId, testUser);
    });

    test('creates activity with optional time, budget, and note', () async {
      final activity = await service.createActivity(
        title: 'Concert with friends',
        date: DateTime(2026, 10, 25),
        time: '19:30',
        budget: 500000.0,
        note: 'Section B, Row 4',
      );

      expect(activity.activityTime, '19:30');
      expect(activity.budget, 500000.0);
      expect(activity.note, 'Section B, Row 4');
    });

    test('validates title is not empty', () async {
      expect(
        () => service.createActivity(
          title: '   ',
          date: DateTime.now(),
        ),
        throwsArgumentError,
      );
    });

    test('confirmNoSpending marks activity as reviewedNoSpend without creating transactions', () async {
      final activity = await service.createActivity(
        title: 'Walk in the park',
        date: DateTime(2026, 10, 20),
      );

      final reviewed = await service.confirmNoSpending(activity.id);

      expect(reviewed.status, ActivityStatus.reviewedNoSpend);
      expect(reviewed.reviewedAt, isNotNull);
      expect(reviewed.linkedTransactionIds, isEmpty);
    });

    test('addAssociatedTransaction links transaction without auto-completing activity', () async {
      final activity = await service.createActivity(
        title: 'Dinner Party',
        date: DateTime(2026, 10, 20),
        budget: 200000.0,
      );

      // User creates transaction 1
      final withFirstTx = await service.addAssociatedTransaction(
        activity.id,
        'tx-id-100',
      );

      // Invariant: Activity remains upcoming/in review (not marked complete automatically)
      expect(withFirstTx.linkedTransactionIds, contains('tx-id-100'));
      expect(withFirstTx.status, ActivityStatus.upcoming);

      // User creates transaction 2 (multiple transactions can associate)
      final withSecondTx = await service.addAssociatedTransaction(
        activity.id,
        'tx-id-101',
      );
      expect(withSecondTx.linkedTransactionIds.length, 2);
      expect(withSecondTx.status, ActivityStatus.upcoming);

      // User explicitly confirms all transactions are logged
      final completed = await service.markReviewedWithTransaction(activity.id);
      expect(completed.status, ActivityStatus.reviewedRecorded);
      expect(completed.reviewedAt, isNotNull);
    });
  });

  group('ActivityService — Recurrence Handling', () {
    test('creates recurring series with occurrences sharing seriesId', () async {
      const rule = RecurrenceRule(
        freq: RecurrenceFreq.weekly,
        interval: 1,
      );

      final occurrences = await service.createRecurringSeries(
        title: 'Weekly Badminton',
        startDate: DateTime(2026, 10, 1),
        rule: rule,
        time: '18:00',
        budget: 60000.0,
        occurrences: 4,
      );

      expect(occurrences.length, 4);
      final seriesId = occurrences.first.seriesId;
      expect(seriesId, isNotNull);

      for (int i = 0; i < occurrences.length; i++) {
        expect(occurrences[i].seriesId, seriesId);
        expect(occurrences[i].seriesPosition, i);
        expect(occurrences[i].title, 'Weekly Badminton');
        expect(occurrences[i].activityTime, '18:00');
        expect(occurrences[i].status, ActivityStatus.upcoming);
      }

      // Check weekly date progression
      expect(occurrences[0].activityDate, '2026-10-01');
      expect(occurrences[1].activityDate, '2026-10-08');
      expect(occurrences[2].activityDate, '2026-10-15');
      expect(occurrences[3].activityDate, '2026-10-22');
    });

    test('editThisOccurrence modifies single occurrence and marks series exception', () async {
      final occurrences = await service.createRecurringSeries(
        title: 'Weekly Standup',
        startDate: DateTime(2026, 10, 1),
        rule: const RecurrenceRule(freq: RecurrenceFreq.weekly),
        occurrences: 3,
      );

      final secondOcc = occurrences[1];
      final edited = await service.editThisOccurrence(
        secondOcc.id,
        title: 'Special Project Standup',
        time: '14:00',
      );

      expect(edited.id, secondOcc.id);
      expect(edited.title, 'Special Project Standup');
      expect(edited.activityTime, '14:00');
      expect(edited.isSeriesException, true);

      // Other occurrences remain untouched
      final first = await service.getActivityById(occurrences[0].id);
      final third = await service.getActivityById(occurrences[2].id);
      expect(first!.title, 'Weekly Standup');
      expect(third!.title, 'Weekly Standup');
    });

    test('editFutureOccurrences updates series from selected occurrence onward and preserves past', () async {
      final occurrences = await service.createRecurringSeries(
        title: 'Weekly Tennis',
        startDate: DateTime(2026, 10, 1),
        rule: const RecurrenceRule(freq: RecurrenceFreq.weekly),
        occurrences: 4,
      );

      // Mark first occurrence as reviewed
      await service.confirmNoSpending(occurrences[0].id);

      // User edits from occurrence 2 (2026-10-15) onward to new title and time
      final futureUpdated = await service.editFutureOccurrences(
        occurrences[2].id,
        title: 'Weekly Advanced Tennis',
        time: '19:00',
        occurrences: 2,
      );

      expect(futureUpdated.length, 2);
      expect(futureUpdated.first.title, 'Weekly Advanced Tennis');
      expect(futureUpdated.first.activityTime, '19:00');

      // Past occurrence 0 is preserved with reviewed status
      final past = await service.getActivityById(occurrences[0].id);
      expect(past, isNotNull);
      expect(past!.title, 'Weekly Tennis');
      expect(past.status, ActivityStatus.reviewedNoSpend);

      // Occurrence 1 (before the edit point) is preserved
      final occ1 = await service.getActivityById(occurrences[1].id);
      expect(occ1, isNotNull);
      expect(occ1!.title, 'Weekly Tennis');
    });

    test('skipOccurrence marks single occurrence skipped without altering series', () async {
      final occurrences = await service.createRecurringSeries(
        title: 'Gym Session',
        startDate: DateTime(2026, 10, 1),
        rule: const RecurrenceRule(freq: RecurrenceFreq.daily),
        occurrences: 3,
      );

      final skipped = await service.skipOccurrence(occurrences[1].id);
      expect(skipped.status, ActivityStatus.skipped);
      expect(skipped.isSeriesException, true);

      // Others are still upcoming
      final occ0 = await service.getActivityById(occurrences[0].id);
      final occ2 = await service.getActivityById(occurrences[2].id);
      expect(occ0!.status, ActivityStatus.upcoming);
      expect(occ2!.status, ActivityStatus.upcoming);
    });

    test('cancelFutureOccurrences soft-deletes future events while preserving past', () async {
      final occurrences = await service.createRecurringSeries(
        title: 'Weekly Book Club',
        startDate: DateTime(2026, 10, 1),
        rule: const RecurrenceRule(freq: RecurrenceFreq.weekly),
        occurrences: 3,
      );

      await service.confirmNoSpending(occurrences[0].id);

      // Cancel from occurrence 1 onward
      await service.cancelFutureOccurrences(occurrences[1].id);

      // Past remains
      final past = await service.getActivityById(occurrences[0].id);
      expect(past, isNotNull);
      expect(past!.status, ActivityStatus.reviewedNoSpend);

      // Future are soft-deleted
      final cancelled1 = await service.getActivityById(occurrences[1].id);
      final cancelled2 = await service.getActivityById(occurrences[2].id);
      expect(cancelled1, isNull);
      expect(cancelled2, isNull);
    });
  });

  group('ActivityService — Authorization and Isolation', () {
    test('throws StateError when modifying another user activity', () async {
      // Create activity as otherUser
      service.setExplicitUserId(otherUser);
      final otherActivity = await service.createActivity(
        title: 'Other User Private Event',
        date: DateTime(2026, 10, 20),
      );

      // Switch back to testUser
      service.setExplicitUserId(testUser);

      // Attempting to edit or review otherUser's activity must throw
      expect(
        () => service.editActivity(otherActivity.id, title: 'Hacked Title'),
        throwsStateError,
      );
      expect(
        () => service.confirmNoSpending(otherActivity.id),
        throwsStateError,
      );
      expect(
        () => service.skipOccurrence(otherActivity.id),
        throwsStateError,
      );
    });
  });
}
