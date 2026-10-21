import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_activity_repository.dart';
import 'package:peggy/data/models/activity_reminder_prefs.dart';
import 'package:peggy/data/models/calendar_activity.dart';
import 'package:peggy/domain/services/activity_reminder_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late AppDatabase appDatabase;
  late LocalActivityRepository repo;
  late ActivityReminderService reminderService;

  const testUser = 'user_rem_test';

  setUp(() async {
    appDatabase = AppDatabase();
    await appDatabase.initInMemory();
    repo = LocalActivityRepository(appDatabase: appDatabase);
    reminderService = ActivityReminderService(repository: repo);
  });

  tearDown(() async {
    await appDatabase.close();
  });

  group('ActivityReminderService — Scheduling Strategies', () {
    test('schedules untimed activity for next morning at default hour', () async {
      final now = DateTime.now();
      // Future activity: tomorrow
      final eventDate = now.add(const Duration(days: 2));
      final dateStr =
          '${eventDate.year}-${eventDate.month.toString().padLeft(2, '0')}-${eventDate.day.toString().padLeft(2, '0')}';

      final activity = CalendarActivity(
        id: 'act-untimed-1',
        userId: testUser,
        title: 'Untimed Hangout',
        activityDate: dateStr,
        activityTime: null,
        reminderEnabled: true,
        createdAt: now,
        updatedAt: now,
      );

      final prefs = ActivityReminderPrefs(
        userId: testUser,
        remindersEnabled: true,
        untimedFollowupHour: 8,
        untimedFollowupMinute: 30,
        updatedAt: now,
      );

      final state = await reminderService.scheduleFollowUp(activity, prefs);

      expect(state, isNotNull);
      expect(state!.activityId, 'act-untimed-1');
      expect(state.status, 'scheduled');

      // Scheduled for the morning AFTER eventDate
      final expectedMorning = DateTime(
        eventDate.year,
        eventDate.month,
        eventDate.day + 1,
        8,
        30,
      );
      expect(state.scheduledFor, expectedMorning);
    });

    test('schedules timed activity with default next_morning strategy', () async {
      final now = DateTime.now();
      final eventDate = now.add(const Duration(days: 2));
      final dateStr =
          '${eventDate.year}-${eventDate.month.toString().padLeft(2, '0')}-${eventDate.day.toString().padLeft(2, '0')}';

      final activity = CalendarActivity(
        id: 'act-timed-1',
        userId: testUser,
        title: 'Evening Badminton',
        activityDate: dateStr,
        activityTime: '19:00',
        reminderEnabled: true,
        createdAt: now,
        updatedAt: now,
      );

      final prefs = ActivityReminderPrefs(
        userId: testUser,
        remindersEnabled: true,
        timedDelayStrategy: 'next_morning',
        untimedFollowupHour: 8,
        untimedFollowupMinute: 0,
        updatedAt: now,
      );

      final state = await reminderService.scheduleFollowUp(activity, prefs);

      expect(state, isNotNull);
      expect(state!.scheduledFor.hour, 8);
      expect(state.scheduledFor.minute, 0);
      expect(state.scheduledFor.day, eventDate.day + 1);
    });

    test('schedules timed activity with fixed_delay strategy', () async {
      final now = DateTime.now();
      // Future activity: tomorrow at 18:00
      final eventDate = now.add(const Duration(days: 1));
      final dateStr =
          '${eventDate.year}-${eventDate.month.toString().padLeft(2, '0')}-${eventDate.day.toString().padLeft(2, '0')}';

      final activity = CalendarActivity(
        id: 'act-timed-fixed',
        userId: testUser,
        title: 'Cinema Show',
        activityDate: dateStr,
        activityTime: '18:00',
        reminderEnabled: true,
        createdAt: now,
        updatedAt: now,
      );

      final prefs = ActivityReminderPrefs(
        userId: testUser,
        remindersEnabled: true,
        timedDelayStrategy: 'fixed_delay',
        timedFixedDelayMinutes: 180, // 3 hours after event
        updatedAt: now,
      );

      final state = await reminderService.scheduleFollowUp(activity, prefs);

      expect(state, isNotNull);
      final expectedTime = DateTime(
        eventDate.year,
        eventDate.month,
        eventDate.day,
        18,
        0,
      ).add(const Duration(minutes: 180));

      expect(state!.scheduledFor, expectedTime);
    });
  });

  group('ActivityReminderService — Suppression and Idempotency', () {
    test('returns null when reminders globally disabled', () async {
      final now = DateTime.now();
      final activity = CalendarActivity(
        id: 'act-disabled-global',
        userId: testUser,
        title: 'Dinner',
        activityDate: '2026-10-30',
        reminderEnabled: true,
        createdAt: now,
        updatedAt: now,
      );

      final prefs = ActivityReminderPrefs(
        userId: testUser,
        remindersEnabled: false, // master switch off
        updatedAt: now,
      );

      final state = await reminderService.scheduleFollowUp(activity, prefs);
      expect(state, isNull);
    });

    test('returns null when reminders disabled for specific activity', () async {
      final now = DateTime.now();
      final activity = CalendarActivity(
        id: 'act-disabled-local',
        userId: testUser,
        title: 'Quiet Study',
        activityDate: '2026-10-30',
        reminderEnabled: false, // local override off
        createdAt: now,
        updatedAt: now,
      );

      final prefs = ActivityReminderPrefs.defaultsFor(testUser);
      final state = await reminderService.scheduleFollowUp(activity, prefs);
      expect(state, isNull);
    });

    test('prevents duplicate reminders via idempotency key', () async {
      final now = DateTime.now();
      final eventDate = now.add(const Duration(days: 2));
      final dateStr =
          '${eventDate.year}-${eventDate.month.toString().padLeft(2, '0')}-${eventDate.day.toString().padLeft(2, '0')}';

      final activity = CalendarActivity(
        id: 'act-idempotent',
        userId: testUser,
        title: 'Team Meetup',
        activityDate: dateStr,
        createdAt: now,
        updatedAt: now,
      );

      final prefs = ActivityReminderPrefs.defaultsFor(testUser);

      // First call schedules
      final state1 = await reminderService.scheduleFollowUp(activity, prefs);
      expect(state1, isNotNull);

      // Second identical call returns the same reminder without creating duplicate
      final state2 = await reminderService.scheduleFollowUp(activity, prefs);
      expect(state2, isNotNull);
      expect(state2!.id, state1!.id);
      expect(state2.idempotencyKey, state1.idempotencyKey);
    });
  });

  group('ActivityReminderService — Snoozing, Cancellation and Rescheduling', () {
    test('snoozes reminder and moves scheduled_for forward while keeping unresolved', () async {
      final now = DateTime.now();
      final eventDate = now.add(const Duration(days: 2));
      final dateStr =
          '${eventDate.year}-${eventDate.month.toString().padLeft(2, '0')}-${eventDate.day.toString().padLeft(2, '0')}';

      final activity = CalendarActivity(
        id: 'act-snooze-test',
        userId: testUser,
        title: 'Post-Activity Review',
        activityDate: dateStr,
        createdAt: now,
        updatedAt: now,
      );

      final prefs = ActivityReminderPrefs.defaultsFor(testUser);
      final state = await reminderService.scheduleFollowUp(activity, prefs);
      expect(state, isNotNull);

      // User snoozes by 90 minutes
      await reminderService.snoozeForActivity(activity.id, snoozeMinutes: 90);

      final saved = await repo.getReminderState(state!.idempotencyKey);
      expect(saved!.status, 'snoozed');
      expect(saved.snoozedUntil, isNotNull);
      expect(
        saved.scheduledFor.isAfter(DateTime.now().add(const Duration(minutes: 85))),
        true,
      );
    });

    test('cancels reminders when activity is cancelled or reviewed', () async {
      final now = DateTime.now();
      final eventDate = now.add(const Duration(days: 2));
      final dateStr =
          '${eventDate.year}-${eventDate.month.toString().padLeft(2, '0')}-${eventDate.day.toString().padLeft(2, '0')}';

      final activity = CalendarActivity(
        id: 'act-cancel-rem',
        userId: testUser,
        title: 'Cancelled Outing',
        activityDate: dateStr,
        createdAt: now,
        updatedAt: now,
      );

      final prefs = ActivityReminderPrefs.defaultsFor(testUser);
      final state = await reminderService.scheduleFollowUp(activity, prefs);
      expect(state, isNotNull);

      await reminderService.cancelFollowUps(activity.id);

      final saved = await repo.getReminderState(state!.idempotencyKey);
      expect(saved!.status, 'cancelled');
    });

    test('reschedules reminder after event date/time change', () async {
      final now = DateTime.now();
      final eventDate1 = now.add(const Duration(days: 2));
      final dateStr1 =
          '${eventDate1.year}-${eventDate1.month.toString().padLeft(2, '0')}-${eventDate1.day.toString().padLeft(2, '0')}';

      final activity1 = CalendarActivity(
        id: 'act-resched',
        userId: testUser,
        title: 'Dinner Date',
        activityDate: dateStr1,
        createdAt: now,
        updatedAt: now,
      );

      final prefs = ActivityReminderPrefs.defaultsFor(testUser);
      final state1 = await reminderService.scheduleFollowUp(activity1, prefs);

      // Event is moved 3 days further
      final eventDate2 = now.add(const Duration(days: 5));
      final dateStr2 =
          '${eventDate2.year}-${eventDate2.month.toString().padLeft(2, '0')}-${eventDate2.day.toString().padLeft(2, '0')}';
      final activity2 = activity1.copyWith(activityDate: dateStr2);

      final state2 = await reminderService.rescheduleFollowUp(activity2, prefs);

      expect(state2, isNotNull);
      expect(state2!.id, isNot(state1!.id));
      expect(state2.scheduledFor.isAfter(state1.scheduledFor), true);

      // Old reminder was cancelled
      final oldState = await repo.getReminderState(state1.idempotencyKey);
      expect(oldState!.status, 'cancelled');
    });
  });
}
