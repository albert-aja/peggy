import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/activity_reminder_prefs.dart';
import 'package:peggy/data/models/calendar_activity.dart';

void main() {
  group('ActivityStatus', () {
    test('value and round-trip string parsing', () {
      expect(ActivityStatus.upcoming.value, 'upcoming');
      expect(ActivityStatus.awaitingReview.value, 'awaiting_review');
      expect(ActivityStatus.reviewedRecorded.value, 'reviewed_recorded');
      expect(ActivityStatus.reviewedNoSpend.value, 'reviewed_no_spend');
      expect(ActivityStatus.skipped.value, 'skipped');
      expect(ActivityStatus.cancelled.value, 'cancelled');

      expect(ActivityStatusX.fromString('upcoming'), ActivityStatus.upcoming);
      expect(ActivityStatusX.fromString('awaiting_review'), ActivityStatus.awaitingReview);
      expect(ActivityStatusX.fromString('reviewed_recorded'), ActivityStatus.reviewedRecorded);
      expect(ActivityStatusX.fromString('reviewed_no_spend'), ActivityStatus.reviewedNoSpend);
      expect(ActivityStatusX.fromString('skipped'), ActivityStatus.skipped);
      expect(ActivityStatusX.fromString('cancelled'), ActivityStatus.cancelled);
      expect(ActivityStatusX.fromString('unknown_value'), ActivityStatus.upcoming);
    });

    test('isReviewed predicate', () {
      expect(ActivityStatus.upcoming.isReviewed, false);
      expect(ActivityStatus.awaitingReview.isReviewed, false);
      expect(ActivityStatus.reviewedRecorded.isReviewed, true);
      expect(ActivityStatus.reviewedNoSpend.isReviewed, true);
      expect(ActivityStatus.skipped.isReviewed, false);
      expect(ActivityStatus.cancelled.isReviewed, false);
    });

    test('isActive predicate', () {
      expect(ActivityStatus.upcoming.isActive, true);
      expect(ActivityStatus.awaitingReview.isActive, true);
      expect(ActivityStatus.reviewedRecorded.isActive, false);
      expect(ActivityStatus.reviewedNoSpend.isActive, false);
      expect(ActivityStatus.skipped.isActive, false);
      expect(ActivityStatus.cancelled.isActive, false);
    });
  });

  group('RecurrenceRule', () {
    test('serializes and deserializes correctly', () {
      const rule = RecurrenceRule(
        freq: RecurrenceFreq.weekly,
        interval: 2,
        byDay: ['MO', 'TH'],
        count: 10,
        until: '2026-12-31',
      );

      final encoded = rule.encode();
      final decoded = RecurrenceRule.decode(encoded);

      expect(decoded, isNotNull);
      expect(decoded!.freq, RecurrenceFreq.weekly);
      expect(decoded.interval, 2);
      expect(decoded.byDay, ['MO', 'TH']);
      expect(decoded.count, 10);
      expect(decoded.until, '2026-12-31');
    });

    test('handles empty and null decode gracefully', () {
      expect(RecurrenceRule.decode(null), isNull);
      expect(RecurrenceRule.decode(''), isNull);
      expect(RecurrenceRule.decode('invalid json'), isNull);
    });
  });

  group('CalendarActivity Model', () {
    test('creates activity with required fields only', () {
      final now = DateTime.now();
      final activity = CalendarActivity(
        id: 'act-1',
        userId: 'user-1',
        title: 'Lunch with team',
        activityDate: '2026-10-20',
        createdAt: now,
        updatedAt: now,
      );

      expect(activity.id, 'act-1');
      expect(activity.userId, 'user-1');
      expect(activity.title, 'Lunch with team');
      expect(activity.activityDate, '2026-10-20');
      expect(activity.activityTime, isNull);
      expect(activity.budget, isNull);
      expect(activity.note, isNull);
      expect(activity.recurrenceRule, isNull);
      expect(activity.seriesId, isNull);
      expect(activity.seriesPosition, 0);
      expect(activity.isSeriesException, false);
      expect(activity.status, ActivityStatus.upcoming);
      expect(activity.reminderEnabled, true);
      expect(activity.isRecurring, false);
      expect(activity.linkedTransactionIds, isEmpty);
    });

    test('creates activity with optional time, budget, and notes', () {
      final now = DateTime.now();
      final activity = CalendarActivity(
        id: 'act-2',
        userId: 'user-1',
        title: 'Badminton Tournament',
        activityDate: '2026-10-22',
        activityTime: '18:30',
        budget: 150000.0,
        note: 'Bring racket and grip',
        createdAt: now,
        updatedAt: now,
      );

      expect(activity.activityTime, '18:30');
      expect(activity.timeOfDay, const TimeOfDay(hour: 18, minute: 30));
      expect(activity.budget, 150000.0);
      expect(activity.note, 'Bring racket and grip');
      expect(activity.date, DateTime(2026, 10, 22));
    });

    test('to-and-from SQLite map round-trip', () {
      final now = DateTime.parse('2026-10-16T12:00:00.000Z');
      const rule = RecurrenceRule(freq: RecurrenceFreq.weekly, interval: 1);
      final activity = CalendarActivity(
        id: 'act-3',
        userId: 'user-42',
        title: 'Weekly Meetup',
        activityDate: '2026-10-25',
        activityTime: '10:00',
        budget: 50000.0,
        note: 'Café meeting',
        recurrenceRule: rule,
        seriesId: 'series-999',
        seriesPosition: 3,
        isSeriesException: true,
        status: ActivityStatus.awaitingReview,
        reminderEnabled: true,
        reminderOverrides: '{"custom":true}',
        reviewedAt: now,
        associatedTransactionIds: '["tx-1","tx-2"]',
        syncStatus: 'synced',
        version: 2,
        isDeleted: false,
        createdAt: now,
        updatedAt: now,
      );

      final map = activity.toMap();
      final restored = CalendarActivity.fromMap(map);

      expect(restored.id, activity.id);
      expect(restored.userId, activity.userId);
      expect(restored.title, activity.title);
      expect(restored.activityDate, activity.activityDate);
      expect(restored.activityTime, activity.activityTime);
      expect(restored.budget, activity.budget);
      expect(restored.note, activity.note);
      expect(restored.recurrenceRule?.freq, RecurrenceFreq.weekly);
      expect(restored.seriesId, 'series-999');
      expect(restored.seriesPosition, 3);
      expect(restored.isSeriesException, true);
      expect(restored.status, ActivityStatus.awaitingReview);
      expect(restored.reminderEnabled, true);
      expect(restored.reminderOverrides, '{"custom":true}');
      expect(restored.linkedTransactionIds, ['tx-1', 'tx-2']);
      expect(restored.syncStatus, 'synced');
      expect(restored.version, 2);
      expect(restored.isDeleted, false);
    });

    test('copyWith updates fields while preserving existing ones', () {
      final now = DateTime.now();
      final initial = CalendarActivity(
        id: 'act-4',
        userId: 'user-1',
        title: 'Original Title',
        activityDate: '2026-10-20',
        budget: 100000.0,
        createdAt: now,
        updatedAt: now,
      );

      final updated = initial.copyWith(
        title: 'Updated Title',
        status: ActivityStatus.reviewedRecorded,
      );

      expect(updated.title, 'Updated Title');
      expect(updated.status, ActivityStatus.reviewedRecorded);
      expect(updated.budget, 100000.0);
      expect(updated.id, 'act-4');
    });
  });

  group('ActivityReminderPrefs Model', () {
    test('defaultsFor creates expected defaults', () {
      final prefs = ActivityReminderPrefs.defaultsFor('user-abc');

      expect(prefs.userId, 'user-abc');
      expect(prefs.remindersEnabled, true);
      expect(prefs.untimedFollowupHour, 8);
      expect(prefs.untimedFollowupMinute, 0);
      expect(prefs.timedDelayStrategy, 'next_morning');
      expect(prefs.timedFixedDelayMinutes, 0);
      expect(prefs.snoozeMinutes, 60);
    });

    test('round-trip map serialization', () {
      final now = DateTime.parse('2026-10-16T10:00:00.000Z');
      final prefs = ActivityReminderPrefs(
        userId: 'u-1',
        remindersEnabled: false,
        untimedFollowupHour: 9,
        untimedFollowupMinute: 30,
        timedDelayStrategy: 'fixed_delay',
        timedFixedDelayMinutes: 120,
        snoozeMinutes: 30,
        updatedAt: now,
      );

      final map = prefs.toMap();
      final restored = ActivityReminderPrefs.fromMap(map);

      expect(restored.userId, 'u-1');
      expect(restored.remindersEnabled, false);
      expect(restored.untimedFollowupHour, 9);
      expect(restored.untimedFollowupMinute, 30);
      expect(restored.timedDelayStrategy, 'fixed_delay');
      expect(restored.timedFixedDelayMinutes, 120);
      expect(restored.snoozeMinutes, 30);
    });
  });

  group('ActivityReminderState Model', () {
    test('round-trip map serialization', () {
      final now = DateTime.parse('2026-10-16T10:00:00.000Z');
      final state = ActivityReminderState(
        id: 'rem-1',
        activityId: 'act-1',
        followUpStage: 'post_activity',
        scheduledFor: now.add(const Duration(hours: 20)),
        idempotencyKey: 'act-1_post_activity_2026-10-17',
        status: 'scheduled',
        createdAt: now,
        updatedAt: now,
      );

      final map = state.toMap();
      final restored = ActivityReminderState.fromMap(map);

      expect(restored.id, 'rem-1');
      expect(restored.activityId, 'act-1');
      expect(restored.followUpStage, 'post_activity');
      expect(restored.idempotencyKey, 'act-1_post_activity_2026-10-17');
      expect(restored.status, 'scheduled');
    });
  });
}
