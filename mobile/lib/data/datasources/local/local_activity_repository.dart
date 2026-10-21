import 'package:sqflite/sqflite.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/calendar_activity.dart';
import 'package:peggy/data/models/activity_reminder_prefs.dart';

/// Provides SQLite access for calendar activities, reminder state, and
/// reminder preferences. Follows the same patterns as
/// [LocalTransactionRepository].
class LocalActivityRepository {
  final AppDatabase _appDatabase;

  LocalActivityRepository({AppDatabase? appDatabase})
      : _appDatabase = appDatabase ?? AppDatabase();

  Future<Database> get _db => _appDatabase.database;

  // ─────────────────────────────────────────────────────────────────────────
  // Calendar activities
  // ─────────────────────────────────────────────────────────────────────────

  /// Returns all non-deleted activities for [userId] on [date] (YYYY-MM-DD).
  Future<List<CalendarActivity>> getActivitiesForDate(
    String userId,
    String date,
  ) async {
    final db = await _db;
    final rows = await db.query(
      'calendar_activities',
      where: 'user_id = ? AND activity_date = ? AND is_deleted = 0',
      whereArgs: [userId, date],
      orderBy: 'series_position ASC, created_at ASC',
    );
    return rows.map(CalendarActivity.fromMap).toList();
  }

  /// Returns all non-deleted activities for [userId] in [month]
  /// (YYYY-MM, e.g. '2026-10').
  Future<List<CalendarActivity>> getActivitiesForMonth(
    String userId,
    String month,
  ) async {
    final db = await _db;
    final rows = await db.query(
      'calendar_activities',
      where:
          "user_id = ? AND activity_date LIKE ? AND is_deleted = 0",
      whereArgs: [userId, '$month%'],
      orderBy: 'activity_date ASC, series_position ASC',
    );
    return rows.map(CalendarActivity.fromMap).toList();
  }

  /// Returns all dates (YYYY-MM-DD) in [month] that have at least one
  /// non-deleted, non-cancelled, non-skipped activity.
  Future<Set<String>> getActiveDateStringsForMonth(
    String userId,
    String month,
  ) async {
    final db = await _db;
    final rows = await db.rawQuery(
      '''
      SELECT DISTINCT activity_date
      FROM calendar_activities
      WHERE user_id = ?
        AND activity_date LIKE ?
        AND is_deleted = 0
        AND status NOT IN ('cancelled', 'skipped')
      ''',
      [userId, '$month%'],
    );
    return rows
        .map((r) => r['activity_date'] as String)
        .toSet();
  }

  /// Returns a single activity by [id].
  Future<CalendarActivity?> getActivityById(String id) async {
    final db = await _db;
    final rows = await db.query(
      'calendar_activities',
      where: 'id = ? AND is_deleted = 0',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CalendarActivity.fromMap(rows.first);
  }

  /// Returns all occurrences in a series (by [seriesId]), ordered by position.
  Future<List<CalendarActivity>> getSeriesOccurrences(
    String userId,
    String seriesId,
  ) async {
    final db = await _db;
    final rows = await db.query(
      'calendar_activities',
      where:
          'user_id = ? AND series_id = ? AND is_deleted = 0',
      whereArgs: [userId, seriesId],
      orderBy: 'series_position ASC',
    );
    return rows.map(CalendarActivity.fromMap).toList();
  }

  /// Returns upcoming (future) occurrences in a series from [fromDate] onward.
  Future<List<CalendarActivity>> getFutureSeriesOccurrences(
    String userId,
    String seriesId,
    String fromDate,
  ) async {
    final db = await _db;
    final rows = await db.query(
      'calendar_activities',
      where:
          "user_id = ? AND series_id = ? AND activity_date >= ? AND is_deleted = 0 AND status NOT IN ('cancelled','skipped')",
      whereArgs: [userId, seriesId, fromDate],
      orderBy: 'activity_date ASC',
    );
    return rows.map(CalendarActivity.fromMap).toList();
  }

  /// Returns all activities that are past their date and still
  /// in 'upcoming' status (candidates for marking as awaiting_review).
  Future<List<CalendarActivity>> getPastUpcomingActivities(
    String userId,
    String beforeDate,
  ) async {
    final db = await _db;
    final rows = await db.query(
      'calendar_activities',
      where:
          "user_id = ? AND activity_date < ? AND status = 'upcoming' AND is_deleted = 0",
      whereArgs: [userId, beforeDate],
      orderBy: 'activity_date ASC',
    );
    return rows.map(CalendarActivity.fromMap).toList();
  }

  /// Insert a new activity. Throws if the id already exists.
  Future<void> insertActivity(CalendarActivity activity) async {
    final db = await _db;
    await db.insert(
      'calendar_activities',
      activity.toMap(),
      conflictAlgorithm: ConflictAlgorithm.fail,
    );
  }

  /// Upsert an activity (insert or replace).
  Future<void> upsertActivity(CalendarActivity activity) async {
    final db = await _db;
    await db.insert(
      'calendar_activities',
      activity.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Update specific fields of an activity by id.
  Future<void> updateActivity(CalendarActivity activity) async {
    final db = await _db;
    await db.update(
      'calendar_activities',
      activity.toMap(),
      where: 'id = ?',
      whereArgs: [activity.id],
    );
  }

  /// Soft-delete a single activity by id.
  Future<void> softDeleteActivity(String id) async {
    final db = await _db;
    await db.update(
      'calendar_activities',
      {
        'is_deleted': 1,
        'sync_status': 'pending',
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Soft-delete all future occurrences of a series from [fromDate] onward.
  Future<int> softDeleteFutureSeriesOccurrences(
    String userId,
    String seriesId,
    String fromDate,
  ) async {
    final db = await _db;
    return await db.update(
      'calendar_activities',
      {
        'is_deleted': 1,
        'sync_status': 'pending',
        'updated_at': DateTime.now().toIso8601String(),
      },
      where:
          "user_id = ? AND series_id = ? AND activity_date >= ? AND is_deleted = 0 AND status NOT IN ('reviewed_recorded','reviewed_no_spend')",
      whereArgs: [userId, seriesId, fromDate],
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Reminder state
  // ─────────────────────────────────────────────────────────────────────────

  Future<ActivityReminderState?> getReminderState(
    String idempotencyKey,
  ) async {
    final db = await _db;
    final rows = await db.query(
      'activity_reminder_state',
      where: 'idempotency_key = ?',
      whereArgs: [idempotencyKey],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ActivityReminderState.fromMap(rows.first);
  }

  Future<List<ActivityReminderState>> getDueReminders(
    DateTime upTo,
  ) async {
    final db = await _db;
    final rows = await db.query(
      'activity_reminder_state',
      where:
          "status IN ('scheduled','snoozed') AND scheduled_for <= ?",
      whereArgs: [upTo.toIso8601String()],
      orderBy: 'scheduled_for ASC',
    );
    return rows.map(ActivityReminderState.fromMap).toList();
  }

  Future<List<ActivityReminderState>> getRemindersForActivity(
    String activityId,
  ) async {
    final db = await _db;
    final rows = await db.query(
      'activity_reminder_state',
      where: 'activity_id = ?',
      whereArgs: [activityId],
    );
    return rows.map(ActivityReminderState.fromMap).toList();
  }

  Future<void> upsertReminderState(ActivityReminderState state) async {
    final db = await _db;
    await db.insert(
      'activity_reminder_state',
      state.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateReminderStatus(
    String id, {
    required String status,
    DateTime? snoozedUntil,
  }) async {
    final db = await _db;
    final map = <String, dynamic>{
      'status': status,
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (snoozedUntil != null) {
      map['snoozed_until'] = snoozedUntil.toIso8601String();
      map['scheduled_for'] = snoozedUntil.toIso8601String();
    }
    await db.update(
      'activity_reminder_state',
      map,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> cancelRemindersForActivity(String activityId) async {
    final db = await _db;
    await db.update(
      'activity_reminder_state',
      {
        'status': 'cancelled',
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: "activity_id = ? AND status IN ('scheduled','snoozed')",
      whereArgs: [activityId],
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Reminder preferences
  // ─────────────────────────────────────────────────────────────────────────

  Future<ActivityReminderPrefs?> getReminderPrefs(String userId) async {
    final db = await _db;
    final rows = await db.query(
      'activity_reminder_prefs',
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ActivityReminderPrefs.fromMap(rows.first);
  }

  Future<void> upsertReminderPrefs(ActivityReminderPrefs prefs) async {
    final db = await _db;
    await db.insert(
      'activity_reminder_prefs',
      prefs.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
