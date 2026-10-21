import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/data/datasources/local/local_activity_repository.dart';
import 'package:peggy/data/models/calendar_activity.dart';

/// Business-logic service for calendar activities.
///
/// Key invariants:
///   - Creating an activity never creates a financial transaction.
///   - Reviewing an activity never mutates pocket balances.
///   - A transaction recorded on the same date does NOT automatically
///     resolve an activity.
class ActivityService {
  static final ActivityService _instance = ActivityService._internal();

  final LocalActivityRepository _repo;
  final _uuid = const Uuid();

  factory ActivityService({LocalActivityRepository? repository}) {
    if (repository != null) {
      return ActivityService._custom(repository);
    }
    return _instance;
  }

  ActivityService._internal()
      : _repo = LocalActivityRepository();

  ActivityService._custom(this._repo);

  String? _explicitUserId;

  void setExplicitUserId(String? id) {
    _explicitUserId = id;
  }

  String get _activeUserId {
    if (_explicitUserId != null && _explicitUserId!.isNotEmpty) {
      return _explicitUserId!;
    }
    try {
      final session = Supabase.instance.client.auth.currentSession;
      return session?.user.id ?? 'guest_user';
    } catch (_) {
      return 'guest_user';
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Read operations
  // ─────────────────────────────────────────────────────────────────────────

  Future<List<CalendarActivity>> getActivitiesForDate(DateTime date) async {
    final userId = _activeUserId;
    final dateStr = _dateStr(date);
    return _repo.getActivitiesForDate(userId, dateStr);
  }

  Future<List<CalendarActivity>> getActivitiesForMonth(DateTime month) async {
    final userId = _activeUserId;
    final monthStr = _monthStr(month);
    return _repo.getActivitiesForMonth(userId, monthStr);
  }

  /// Returns the set of date strings (YYYY-MM-DD) in [month] that have
  /// at least one active activity — used to render dots in the calendar grid.
  Future<Set<String>> getActiveDateStringsForMonth(DateTime month) async {
    final userId = _activeUserId;
    final monthStr = _monthStr(month);
    return _repo.getActiveDateStringsForMonth(userId, monthStr);
  }

  Future<CalendarActivity?> getActivityById(String id) async {
    return _repo.getActivityById(id);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Create
  // ─────────────────────────────────────────────────────────────────────────

  /// Creates a single (non-recurring) activity.
  /// Returns the created activity.
  Future<CalendarActivity> createActivity({
    required String title,
    required DateTime date,
    String? time,  // HH:mm
    double? budget,
    String? note,
    bool reminderEnabled = true,
    String? reminderOverrides,
  }) async {
    final userId = _activeUserId;
    final now = DateTime.now();
    final activity = CalendarActivity(
      id: _uuid.v4(),
      userId: userId,
      title: title.trim(),
      activityDate: _dateStr(date),
      activityTime: time,
      budget: budget,
      note: note?.trim(),
      reminderEnabled: reminderEnabled,
      reminderOverrides: reminderOverrides,
      createdAt: now,
      updatedAt: now,
    );
    _validateTitle(activity.title);
    await _repo.insertActivity(activity);
    return activity;
  }

  /// Creates a recurring activity series, materializing [occurrences] individual
  /// rows. Each occurrence shares the same [seriesId].
  ///
  /// Returns the list of created activity occurrences.
  Future<List<CalendarActivity>> createRecurringSeries({
    required String title,
    required DateTime startDate,
    required RecurrenceRule rule,
    String? time,
    double? budget,
    String? note,
    bool reminderEnabled = true,
    String? reminderOverrides,
    int occurrences = 52,  // default: generate up to 52 occurrences
  }) async {
    final userId = _activeUserId;
    final seriesId = _uuid.v4();
    final now = DateTime.now();
    _validateTitle(title.trim());

    final dates = _generateOccurrenceDates(startDate, rule, maxCount: occurrences);
    final activities = <CalendarActivity>[];

    for (int i = 0; i < dates.length; i++) {
      final activity = CalendarActivity(
        id: _uuid.v4(),
        userId: userId,
        title: title.trim(),
        activityDate: _dateStr(dates[i]),
        activityTime: time,
        budget: budget,
        note: note?.trim(),
        recurrenceRule: rule,
        seriesId: seriesId,
        seriesPosition: i,
        reminderEnabled: reminderEnabled,
        reminderOverrides: reminderOverrides,
        createdAt: now,
        updatedAt: now,
      );
      activities.add(activity);
    }

    for (final a in activities) {
      await _repo.insertActivity(a);
    }
    return activities;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Update — single occurrence
  // ─────────────────────────────────────────────────────────────────────────

  /// Edit only this occurrence. Marks it as a series exception.
  Future<CalendarActivity> editThisOccurrence(
    String activityId, {
    String? title,
    DateTime? date,
    String? time,
    double? budget,
    String? note,
    bool? reminderEnabled,
    String? reminderOverrides,
  }) async {
    final existing = await _requireActivity(activityId);
    final now = DateTime.now();
    final updated = existing.copyWith(
      title: title?.trim() ?? existing.title,
      activityDate: date != null ? _dateStr(date) : existing.activityDate,
      activityTime: time ?? existing.activityTime,
      budget: budget ?? existing.budget,
      note: note?.trim() ?? existing.note,
      reminderEnabled: reminderEnabled ?? existing.reminderEnabled,
      reminderOverrides: reminderOverrides ?? existing.reminderOverrides,
      isSeriesException: true,
      syncStatus: 'pending',
      version: existing.version + 1,
      updatedAt: now,
    );
    _validateTitle(updated.title);
    await _repo.updateActivity(updated);
    return updated;
  }

  /// Edit a non-recurring activity (same as editThisOccurrence but cleaner API).
  Future<CalendarActivity> editActivity(
    String activityId, {
    String? title,
    DateTime? date,
    String? time,
    double? budget,
    String? note,
    bool? reminderEnabled,
    String? reminderOverrides,
  }) async {
    return editThisOccurrence(
      activityId,
      title: title,
      date: date,
      time: time,
      budget: budget,
      note: note,
      reminderEnabled: reminderEnabled,
      reminderOverrides: reminderOverrides,
    );
  }

  /// Edit this and all future occurrences in the series.
  ///
  /// Soft-deletes all unreviewed occurrences from [activityId]'s date onward,
  /// then generates new occurrences from that date using [newRule] (or the
  /// existing rule). Historical/reviewed occurrences are preserved.
  Future<List<CalendarActivity>> editFutureOccurrences(
    String activityId, {
    required String title,
    RecurrenceRule? newRule,
    String? time,
    double? budget,
    String? note,
    bool? reminderEnabled,
    String? reminderOverrides,
    int occurrences = 52,
  }) async {
    _validateTitle(title.trim());
    final existing = await _requireActivity(activityId);
    if (existing.seriesId == null) {
      throw ArgumentError('Activity is not part of a series');
    }

    final fromDate = existing.activityDate;
    await _repo.softDeleteFutureSeriesOccurrences(
      _activeUserId,
      existing.seriesId!,
      fromDate,
    );

    final startDate = existing.date;
    final rule = newRule ?? existing.recurrenceRule!;
    final dates = _generateOccurrenceDates(startDate, rule, maxCount: occurrences);
    final now = DateTime.now();
    final seriesId = existing.seriesId!;
    final activities = <CalendarActivity>[];

    // Determine next position from existing series length
    final allOccurrences = await _repo.getSeriesOccurrences(_activeUserId, seriesId);
    final basePosition = allOccurrences.isEmpty
        ? 0
        : allOccurrences.map((a) => a.seriesPosition).reduce((a, b) => a > b ? a : b) + 1;

    for (int i = 0; i < dates.length; i++) {
      final activity = CalendarActivity(
        id: _uuid.v4(),
        userId: _activeUserId,
        title: title.trim(),
        activityDate: _dateStr(dates[i]),
        activityTime: time ?? existing.activityTime,
        budget: budget ?? existing.budget,
        note: note?.trim() ?? existing.note,
        recurrenceRule: rule,
        seriesId: seriesId,
        seriesPosition: basePosition + i,
        reminderEnabled: reminderEnabled ?? existing.reminderEnabled,
        reminderOverrides: reminderOverrides ?? existing.reminderOverrides,
        createdAt: now,
        updatedAt: now,
      );
      activities.add(activity);
    }

    for (final a in activities) {
      await _repo.insertActivity(a);
    }
    return activities;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Cancel / skip
  // ─────────────────────────────────────────────────────────────────────────

  /// Skip a single occurrence. Does not affect other occurrences.
  Future<CalendarActivity> skipOccurrence(String activityId) async {
    final existing = await _requireActivity(activityId);
    final updated = existing.copyWith(
      status: ActivityStatus.skipped,
      isSeriesException: existing.isRecurring,
      syncStatus: 'pending',
      updatedAt: DateTime.now(),
    );
    await _repo.updateActivity(updated);
    return updated;
  }

  /// Cancel a single non-recurring activity or one occurrence.
  Future<CalendarActivity> cancelActivity(String activityId) async {
    final existing = await _requireActivity(activityId);
    final updated = existing.copyWith(
      status: ActivityStatus.cancelled,
      isSeriesException: existing.isRecurring,
      syncStatus: 'pending',
      updatedAt: DateTime.now(),
    );
    await _repo.updateActivity(updated);
    return updated;
  }

  /// Cancel all unreviewed future occurrences in a series from [activityId]'s date.
  Future<void> cancelFutureOccurrences(String activityId) async {
    final existing = await _requireActivity(activityId);
    if (existing.seriesId == null) return;
    await _repo.softDeleteFutureSeriesOccurrences(
      _activeUserId,
      existing.seriesId!,
      existing.activityDate,
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Follow-up / review
  // ─────────────────────────────────────────────────────────────────────────

  /// Move activity to awaiting_review. Called by the reminder scheduler
  /// after the activity's follow-up time has passed.
  Future<CalendarActivity> markAwaitingReview(String activityId) async {
    final existing = await _requireActivity(activityId);
    if (existing.status != ActivityStatus.upcoming) return existing;
    final updated = existing.copyWith(
      status: ActivityStatus.awaitingReview,
      syncStatus: 'pending',
      updatedAt: DateTime.now(),
    );
    await _repo.updateActivity(updated);
    return updated;
  }

  /// User confirmed no spending — marks as reviewed without creating a transaction.
  Future<CalendarActivity> confirmNoSpending(String activityId) async {
    final existing = await _requireActivity(activityId);
    final updated = existing.copyWith(
      status: ActivityStatus.reviewedNoSpend,
      reviewedAt: DateTime.now(),
      syncStatus: 'pending',
      updatedAt: DateTime.now(),
    );
    await _repo.updateActivity(updated);
    return updated;
  }

  /// Associate a transaction ID with an activity (after user records an expense).
  /// Does NOT automatically mark the activity as reviewed — the user must
  /// explicitly confirm all spending is recorded.
  Future<CalendarActivity> addAssociatedTransaction(
    String activityId,
    String transactionId,
  ) async {
    final existing = await _requireActivity(activityId);
    final currentIds = existing.linkedTransactionIds;
    if (!currentIds.contains(transactionId)) {
      currentIds.add(transactionId);
    }
    final updated = existing.copyWith(
      associatedTransactionIds: jsonEncode(currentIds),
      syncStatus: 'pending',
      updatedAt: DateTime.now(),
    );
    await _repo.updateActivity(updated);
    return updated;
  }

  /// Mark activity as reviewed+recorded (user confirmed all spending is logged).
  Future<CalendarActivity> markReviewedWithTransaction(
    String activityId,
  ) async {
    final existing = await _requireActivity(activityId);
    final updated = existing.copyWith(
      status: ActivityStatus.reviewedRecorded,
      reviewedAt: DateTime.now(),
      syncStatus: 'pending',
      updatedAt: DateTime.now(),
    );
    await _repo.updateActivity(updated);
    return updated;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Helpers
  // ─────────────────────────────────────────────────────────────────────────

  static String _dateStr(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String _monthStr(DateTime m) =>
      '${m.year.toString().padLeft(4, '0')}-${m.month.toString().padLeft(2, '0')}';

  void _validateTitle(String title) {
    if (title.isEmpty) throw ArgumentError('Activity title cannot be empty');
  }

  Future<CalendarActivity> _requireActivity(String id) async {
    final activity = await _repo.getActivityById(id);
    if (activity == null) throw StateError('Activity not found: $id');
    // Authorization: only the active user may modify their own activities
    if (activity.userId != _activeUserId) {
      throw StateError('Unauthorized: activity belongs to another user');
    }
    return activity;
  }

  /// Generates occurrence dates from [startDate] according to [rule].
  /// Stops at [rule.count] or [rule.until] or [maxCount], whichever comes first.
  List<DateTime> _generateOccurrenceDates(
    DateTime startDate,
    RecurrenceRule rule, {
    int maxCount = 52,
  }) {
    final dates = <DateTime>[];
    DateTime? untilDate;
    if (rule.until != null) {
      untilDate = DateTime.tryParse(rule.until!);
    }

    final effectiveCount = rule.count ?? maxCount;
    var current = startDate;

    while (dates.length < effectiveCount) {
      if (untilDate != null && current.isAfter(untilDate)) break;
      dates.add(current);
      current = _advance(current, rule);
    }

    return dates;
  }

  DateTime _advance(DateTime from, RecurrenceRule rule) {
    switch (rule.freq) {
      case RecurrenceFreq.daily:
        return from.add(Duration(days: rule.interval));
      case RecurrenceFreq.weekly:
        return from.add(Duration(days: 7 * rule.interval));
      case RecurrenceFreq.monthly:
        final next = DateTime(from.year, from.month + rule.interval, 1);
        final lastDay = DateTime(next.year, next.month + 1, 0).day;
        return DateTime(next.year, next.month, from.day.clamp(1, lastDay));
      case RecurrenceFreq.yearly:
        return DateTime(
          from.year + rule.interval,
          from.month,
          from.day,
        );
    }
  }
}
