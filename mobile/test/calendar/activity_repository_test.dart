import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_activity_repository.dart';
import 'package:peggy/data/models/activity_reminder_prefs.dart';
import 'package:peggy/data/models/calendar_activity.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late AppDatabase appDatabase;
  late LocalActivityRepository repo;

  const userA = 'user_aaa_111';
  const userB = 'user_bbb_222';

  setUp(() async {
    appDatabase = AppDatabase();
    await appDatabase.initInMemory();
    repo = LocalActivityRepository(appDatabase: appDatabase);
  });

  tearDown(() async {
    await appDatabase.close();
  });

  group('LocalActivityRepository — Activity CRUD', () {
    test('inserts and retrieves activity by date and id', () async {
      final now = DateTime.now();
      final activity = CalendarActivity(
        id: 'act-101',
        userId: userA,
        title: 'Team Badminton',
        activityDate: '2026-10-20',
        activityTime: '18:00',
        budget: 75000.0,
        createdAt: now,
        updatedAt: now,
      );

      await repo.insertActivity(activity);

      final byId = await repo.getActivityById('act-101');
      expect(byId, isNotNull);
      expect(byId!.title, 'Team Badminton');
      expect(byId.activityTime, '18:00');
      expect(byId.budget, 75000.0);

      final forDate = await repo.getActivitiesForDate(userA, '2026-10-20');
      expect(forDate.length, 1);
      expect(forDate.first.id, 'act-101');
    });

    test('updates activity fields', () async {
      final now = DateTime.now();
      final activity = CalendarActivity(
        id: 'act-102',
        userId: userA,
        title: 'Dinner',
        activityDate: '2026-10-21',
        createdAt: now,
        updatedAt: now,
      );
      await repo.insertActivity(activity);

      final updated = activity.copyWith(
        title: 'Dinner at Italian Bistro',
        budget: 200000.0,
        status: ActivityStatus.reviewedRecorded,
      );
      await repo.updateActivity(updated);

      final fetched = await repo.getActivityById('act-102');
      expect(fetched!.title, 'Dinner at Italian Bistro');
      expect(fetched.budget, 200000.0);
      expect(fetched.status, ActivityStatus.reviewedRecorded);
    });

    test('soft-deletes activity and excludes it from queries', () async {
      final now = DateTime.now();
      final activity = CalendarActivity(
        id: 'act-103',
        userId: userA,
        title: 'To Be Deleted',
        activityDate: '2026-10-22',
        createdAt: now,
        updatedAt: now,
      );
      await repo.insertActivity(activity);

      await repo.softDeleteActivity('act-103');

      final fetched = await repo.getActivityById('act-103');
      expect(fetched, isNull);

      final forDate = await repo.getActivitiesForDate(userA, '2026-10-22');
      expect(forDate, isEmpty);
    });

    test('enforces data isolation between users', () async {
      final now = DateTime.now();
      await repo.insertActivity(CalendarActivity(
        id: 'act-userA',
        userId: userA,
        title: 'Private Event A',
        activityDate: '2026-10-25',
        createdAt: now,
        updatedAt: now,
      ));

      await repo.insertActivity(CalendarActivity(
        id: 'act-userB',
        userId: userB,
        title: 'Private Event B',
        activityDate: '2026-10-25',
        createdAt: now,
        updatedAt: now,
      ));

      final userAActivities = await repo.getActivitiesForDate(userA, '2026-10-25');
      final userBActivities = await repo.getActivitiesForDate(userB, '2026-10-25');

      expect(userAActivities.length, 1);
      expect(userAActivities.first.id, 'act-userA');

      expect(userBActivities.length, 1);
      expect(userBActivities.first.id, 'act-userB');
    });

    test('getActiveDateStringsForMonth returns distinct active dates', () async {
      final now = DateTime.now();
      await repo.insertActivity(CalendarActivity(
        id: 'act-m1',
        userId: userA,
        title: 'Event 1',
        activityDate: '2026-10-05',
        createdAt: now,
        updatedAt: now,
      ));
      await repo.insertActivity(CalendarActivity(
        id: 'act-m2',
        userId: userA,
        title: 'Event 2',
        activityDate: '2026-10-05', // Same date
        createdAt: now,
        updatedAt: now,
      ));
      await repo.insertActivity(CalendarActivity(
        id: 'act-m3',
        userId: userA,
        title: 'Event 3',
        activityDate: '2026-10-12',
        createdAt: now,
        updatedAt: now,
      ));
      await repo.insertActivity(CalendarActivity(
        id: 'act-m4-cancelled',
        userId: userA,
        title: 'Cancelled Event',
        activityDate: '2026-10-18',
        status: ActivityStatus.cancelled,
        createdAt: now,
        updatedAt: now,
      ));

      final dates = await repo.getActiveDateStringsForMonth(userA, '2026-10');
      expect(dates, contains('2026-10-05'));
      expect(dates, contains('2026-10-12'));
      expect(dates, isNot(contains('2026-10-18'))); // Cancelled excluded
      expect(dates.length, 2);
    });

    test('softDeleteFutureSeriesOccurrences preserves past occurrences', () async {
      final now = DateTime.now();
      const seriesId = 'series-weekly-1';

      // Past occurrence (already reviewed)
      await repo.insertActivity(CalendarActivity(
        id: 'series-occ-1',
        userId: userA,
        title: 'Badminton',
        activityDate: '2026-10-01',
        seriesId: seriesId,
        seriesPosition: 0,
        status: ActivityStatus.reviewedRecorded,
        createdAt: now,
        updatedAt: now,
      ));

      // Present occurrence (selected)
      await repo.insertActivity(CalendarActivity(
        id: 'series-occ-2',
        userId: userA,
        title: 'Badminton',
        activityDate: '2026-10-08',
        seriesId: seriesId,
        seriesPosition: 1,
        status: ActivityStatus.upcoming,
        createdAt: now,
        updatedAt: now,
      ));

      // Future occurrence
      await repo.insertActivity(CalendarActivity(
        id: 'series-occ-3',
        userId: userA,
        title: 'Badminton',
        activityDate: '2026-10-15',
        seriesId: seriesId,
        seriesPosition: 2,
        status: ActivityStatus.upcoming,
        createdAt: now,
        updatedAt: now,
      ));

      // Soft delete from 2026-10-08 onward
      final deletedCount = await repo.softDeleteFutureSeriesOccurrences(
        userA,
        seriesId,
        '2026-10-08',
      );
      expect(deletedCount, 2);

      // Past occurrence still exists
      final past = await repo.getActivityById('series-occ-1');
      expect(past, isNotNull);
      expect(past!.status, ActivityStatus.reviewedRecorded);

      // Future occurrences are soft-deleted
      final present = await repo.getActivityById('series-occ-2');
      expect(present, isNull);
      final future = await repo.getActivityById('series-occ-3');
      expect(future, isNull);
    });
  });

  group('LocalActivityRepository — Reminders and Preferences', () {
    test('upserts and retrieves reminder preferences', () async {
      final initial = await repo.getReminderPrefs(userA);
      expect(initial, isNull);

      final prefs = ActivityReminderPrefs(
        userId: userA,
        remindersEnabled: true,
        untimedFollowupHour: 7,
        untimedFollowupMinute: 30,
        timedDelayStrategy: 'fixed_delay',
        timedFixedDelayMinutes: 45,
        snoozeMinutes: 90,
        updatedAt: DateTime.now(),
      );

      await repo.upsertReminderPrefs(prefs);

      final saved = await repo.getReminderPrefs(userA);
      expect(saved, isNotNull);
      expect(saved!.untimedFollowupHour, 7);
      expect(saved.untimedFollowupMinute, 30);
      expect(saved.timedDelayStrategy, 'fixed_delay');
      expect(saved.timedFixedDelayMinutes, 45);
      expect(saved.snoozeMinutes, 90);
    });

    test('upserts reminder state and enforces idempotency key uniqueness', () async {
      final now = DateTime.now();
      final state1 = ActivityReminderState(
        id: 'rem-id-1',
        activityId: 'act-101',
        scheduledFor: now.add(const Duration(hours: 12)),
        idempotencyKey: 'act-101_post_activity_2026-10-21',
        status: 'scheduled',
        createdAt: now,
        updatedAt: now,
      );

      await repo.upsertReminderState(state1);

      final fetched = await repo.getReminderState('act-101_post_activity_2026-10-21');
      expect(fetched, isNotNull);
      expect(fetched!.id, 'rem-id-1');

      // Re-inserting with replace conflict algorithm updates existing state
      final state2 = state1.copyWith(status: 'snoozed');
      await repo.upsertReminderState(state2);

      final updated = await repo.getReminderState('act-101_post_activity_2026-10-21');
      expect(updated!.status, 'snoozed');
    });

    test('cancels reminders for an activity', () async {
      final now = DateTime.now();
      await repo.upsertReminderState(ActivityReminderState(
        id: 'rem-cancel-1',
        activityId: 'act-200',
        scheduledFor: now.add(const Duration(hours: 5)),
        idempotencyKey: 'act-200_key_1',
        status: 'scheduled',
        createdAt: now,
        updatedAt: now,
      ));

      await repo.cancelRemindersForActivity('act-200');

      final fetched = await repo.getReminderState('act-200_key_1');
      expect(fetched!.status, 'cancelled');
    });

    test('getDueReminders retrieves scheduled and snoozed reminders due now', () async {
      final past = DateTime.now().subtract(const Duration(minutes: 10));
      final future = DateTime.now().add(const Duration(hours: 5));

      await repo.upsertReminderState(ActivityReminderState(
        id: 'rem-due-1',
        activityId: 'act-due-1',
        scheduledFor: past,
        idempotencyKey: 'key_due_1',
        status: 'scheduled',
        createdAt: past,
        updatedAt: past,
      ));

      await repo.upsertReminderState(ActivityReminderState(
        id: 'rem-future-1',
        activityId: 'act-future-1',
        scheduledFor: future,
        idempotencyKey: 'key_future_1',
        status: 'scheduled',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ));

      final due = await repo.getDueReminders(DateTime.now());
      expect(due.any((r) => r.id == 'rem-due-1'), true);
      expect(due.any((r) => r.id == 'rem-future-1'), false);
    });
  });
}
