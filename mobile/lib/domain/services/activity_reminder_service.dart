import 'package:uuid/uuid.dart';
import 'package:peggy/data/datasources/local/local_activity_repository.dart';
import 'package:peggy/data/models/activity_reminder_prefs.dart';
import 'package:peggy/data/models/calendar_activity.dart';

/// Handles scheduling and lifecycle of post-activity follow-up reminders.
///
/// Design decisions:
/// - Default delay: 'next_morning' — both timed and untimed activities
///   receive a follow-up the next morning at the configured hour. This is
///   a user-configurable setting; 'fixed_delay' is available for timed events.
/// - Idempotency: A reminder is identified by
///   {activityId}_{stage}_{YYYY-MM-DD-of-scheduled-date}.
///   Re-scheduling the same activity on the same day is a no-op.
/// - Cancellation: Reminders are cancelled when an activity is
///   skipped, cancelled, or reviewed.
/// - Past-due safety: Activities in the past that are still 'upcoming'
///   are not automatically marked as reviewed; they receive a follow-up
///   at the next configured slot (not retroactively).
class ActivityReminderService {
  static final ActivityReminderService _instance =
      ActivityReminderService._internal();

  final LocalActivityRepository _repo;
  final _uuid = const Uuid();

  factory ActivityReminderService({LocalActivityRepository? repository}) {
    if (repository != null) {
      return ActivityReminderService._custom(repository);
    }
    return _instance;
  }

  ActivityReminderService._internal() : _repo = LocalActivityRepository();
  ActivityReminderService._custom(this._repo);

  // ─────────────────────────────────────────────────────────────────────────
  // Preference management
  // ─────────────────────────────────────────────────────────────────────────

  Future<ActivityReminderPrefs> getPrefs(String userId) async {
    return await _repo.getReminderPrefs(userId) ??
        ActivityReminderPrefs.defaultsFor(userId);
  }

  Future<void> savePrefs(ActivityReminderPrefs prefs) async {
    await _repo.upsertReminderPrefs(prefs);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Scheduling
  // ─────────────────────────────────────────────────────────────────────────

  /// Schedule a post-activity follow-up for [activity].
  ///
  /// If a reminder with the same idempotency key already exists,
  /// this is a no-op (idempotent).
  ///
  /// Returns the reminder state, or null if reminders are globally disabled
  /// or disabled for this activity.
  Future<ActivityReminderState?> scheduleFollowUp(
    CalendarActivity activity,
    ActivityReminderPrefs prefs,
  ) async {
    if (!prefs.remindersEnabled) return null;
    if (!activity.reminderEnabled) return null;
    if (!activity.status.isActive) return null;

    final scheduledFor = _computeFollowUpTime(activity, prefs);
    if (scheduledFor == null) return null;

    // Idempotency key prevents duplicate scheduling
    final iKey = _iKey(activity.id, 'post_activity', scheduledFor);

    final existing = await _repo.getReminderState(iKey);
    if (existing != null && existing.status != 'cancelled') {
      return existing; // already scheduled or delivered
    }

    final state = ActivityReminderState(
      id: _uuid.v4(),
      activityId: activity.id,
      followUpStage: 'post_activity',
      scheduledFor: scheduledFor,
      idempotencyKey: iKey,
      status: 'scheduled',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await _repo.upsertReminderState(state);
    return state;
  }

  /// Reschedule the follow-up after the activity's date or time changes.
  /// Cancels the previous scheduled reminder and creates a new one.
  Future<ActivityReminderState?> rescheduleFollowUp(
    CalendarActivity activity,
    ActivityReminderPrefs prefs,
  ) async {
    await _repo.cancelRemindersForActivity(activity.id);
    return scheduleFollowUp(activity, prefs);
  }

  /// Cancel all pending reminders for an activity (on skip/cancel/review).
  Future<void> cancelFollowUps(String activityId) async {
    await _repo.cancelRemindersForActivity(activityId);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Delivery check (called from app launch / SchedulerService hook)
  // ─────────────────────────────────────────────────────────────────────────

  /// Returns all reminder states that are now due (scheduled_for <= now)
  /// for activities that are still unresolved.
  Future<List<ActivityReminderState>> getDueReminders() async {
    return _repo.getDueReminders(DateTime.now());
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Snooze / dismiss actions
  // ─────────────────────────────────────────────────────────────────────────

  /// Postpone a reminder by [snoozeMinutes]. Updates status to 'snoozed'
  /// and moves scheduled_for forward.
  Future<void> snoozeReminder(
    String reminderId, {
    required int snoozeMinutes,
  }) async {
    final snoozedUntil = DateTime.now().add(Duration(minutes: snoozeMinutes));
    await _repo.updateReminderStatus(
      reminderId,
      status: 'snoozed',
      snoozedUntil: snoozedUntil,
    );
  }

  /// Mark a reminder as delivered (notification was shown).
  Future<void> markDelivered(String reminderId) async {
    await _repo.updateReminderStatus(reminderId, status: 'delivered');
  }

  /// Postpone all active reminders for an activity.
  Future<void> snoozeForActivity(
    String activityId, {
    required int snoozeMinutes,
  }) async {
    final reminders = await _repo.getRemindersForActivity(activityId);
    for (final r in reminders) {
      if (r.status == 'scheduled' || r.status == 'snoozed') {
        await snoozeReminder(r.id, snoozeMinutes: snoozeMinutes);
      }
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Timing computation
  // ─────────────────────────────────────────────────────────────────────────

  /// Computes the DateTime when the follow-up should fire.
  ///
  /// Default behavior (per agreed product decision):
  ///   - Both timed and untimed activities default to 'next_morning'.
  ///   - 'fixed_delay' is a user-configurable alternative for timed events.
  DateTime? _computeFollowUpTime(
    CalendarActivity activity,
    ActivityReminderPrefs prefs,
  ) {
    final activityDate = activity.date;
    final timeOfDay = activity.timeOfDay;

    if (timeOfDay != null &&
        prefs.timedDelayStrategy == 'fixed_delay' &&
        prefs.timedFixedDelayMinutes > 0) {
      // Fixed delay from the event's scheduled time
      final eventDateTime = DateTime(
        activityDate.year,
        activityDate.month,
        activityDate.day,
        timeOfDay.hour,
        timeOfDay.minute,
      );
      final candidate =
          eventDateTime.add(Duration(minutes: prefs.timedFixedDelayMinutes));
      // Never schedule a reminder in the past
      if (candidate.isAfter(DateTime.now())) return candidate;
    }

    // Default: next morning follow-up
    final tomorrow = activityDate.add(const Duration(days: 1));
    final nextMorning = DateTime(
      tomorrow.year,
      tomorrow.month,
      tomorrow.day,
      prefs.untimedFollowupHour,
      prefs.untimedFollowupMinute,
    );

    if (nextMorning.isAfter(DateTime.now())) return nextMorning;

    // Activity is in the past — schedule a follow-up for the next convenient slot
    // (e.g. same-day if it's before the follow-up hour, otherwise tomorrow).
    final todaySlot = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
      prefs.untimedFollowupHour,
      prefs.untimedFollowupMinute,
    );
    if (todaySlot.isAfter(DateTime.now())) return todaySlot;

    // Last resort: 1 hour from now
    return DateTime.now().add(const Duration(hours: 1));
  }

  String _iKey(String activityId, String stage, DateTime scheduledFor) {
    final dateStr =
        '${scheduledFor.year.toString().padLeft(4, '0')}-${scheduledFor.month.toString().padLeft(2, '0')}-${scheduledFor.day.toString().padLeft(2, '0')}';
    return '${activityId}_${stage}_$dateStr';
  }
}
