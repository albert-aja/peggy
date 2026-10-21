import 'dart:convert';
import 'package:flutter/material.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Activity status
// ─────────────────────────────────────────────────────────────────────────────

/// Review state for a planned activity occurrence.
enum ActivityStatus {
  upcoming,
  awaitingReview,
  reviewedRecorded,
  reviewedNoSpend,
  skipped,
  cancelled,
}

extension ActivityStatusX on ActivityStatus {
  String get value {
    switch (this) {
      case ActivityStatus.upcoming:
        return 'upcoming';
      case ActivityStatus.awaitingReview:
        return 'awaiting_review';
      case ActivityStatus.reviewedRecorded:
        return 'reviewed_recorded';
      case ActivityStatus.reviewedNoSpend:
        return 'reviewed_no_spend';
      case ActivityStatus.skipped:
        return 'skipped';
      case ActivityStatus.cancelled:
        return 'cancelled';
    }
  }

  bool get isReviewed =>
      this == ActivityStatus.reviewedRecorded ||
      this == ActivityStatus.reviewedNoSpend;

  bool get isActive =>
      this == ActivityStatus.upcoming || this == ActivityStatus.awaitingReview;

  static ActivityStatus fromString(String s) {
    switch (s) {
      case 'awaiting_review':
        return ActivityStatus.awaitingReview;
      case 'reviewed_recorded':
        return ActivityStatus.reviewedRecorded;
      case 'reviewed_no_spend':
        return ActivityStatus.reviewedNoSpend;
      case 'skipped':
        return ActivityStatus.skipped;
      case 'cancelled':
        return ActivityStatus.cancelled;
      default:
        return ActivityStatus.upcoming;
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Recurrence rule
// ─────────────────────────────────────────────────────────────────────────────

enum RecurrenceFreq { daily, weekly, monthly, yearly }

extension RecurrenceFreqX on RecurrenceFreq {
  String get value {
    switch (this) {
      case RecurrenceFreq.daily:
        return 'daily';
      case RecurrenceFreq.weekly:
        return 'weekly';
      case RecurrenceFreq.monthly:
        return 'monthly';
      case RecurrenceFreq.yearly:
        return 'yearly';
    }
  }

  static RecurrenceFreq fromString(String s) {
    switch (s) {
      case 'daily':
        return RecurrenceFreq.daily;
      case 'weekly':
        return RecurrenceFreq.weekly;
      case 'monthly':
        return RecurrenceFreq.monthly;
      case 'yearly':
        return RecurrenceFreq.yearly;
      default:
        return RecurrenceFreq.weekly;
    }
  }
}

/// Lightweight recurrence rule stored as JSON in SQLite.
class RecurrenceRule {
  final RecurrenceFreq freq;
  final int interval;

  /// Days of week for weekly recurrence (e.g. ['MO','WE','FR']).
  final List<String> byDay;

  /// Total occurrences to generate (null = unlimited / ends by [until]).
  final int? count;

  /// Inclusive end date in YYYY-MM-DD format.
  final String? until;

  const RecurrenceRule({
    required this.freq,
    this.interval = 1,
    this.byDay = const [],
    this.count,
    this.until,
  });

  Map<String, dynamic> toJson() => {
    'freq': freq.value,
    'interval': interval,
    if (byDay.isNotEmpty) 'byday': byDay,
    if (count != null) 'count': count,
    if (until != null) 'until': until,
  };

  factory RecurrenceRule.fromJson(Map<String, dynamic> json) {
    return RecurrenceRule(
      freq: RecurrenceFreqX.fromString(
        json['freq'] as String? ?? 'weekly',
      ),
      interval: (json['interval'] as int?) ?? 1,
      byDay:
          (json['byday'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      count: json['count'] as int?,
      until: json['until'] as String?,
    );
  }

  String encode() => jsonEncode(toJson());

  static RecurrenceRule? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return RecurrenceRule.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CalendarActivity — the core domain object
// ─────────────────────────────────────────────────────────────────────────────

/// A planned activity that may or may not involve spending.
/// Conceptually separate from [Transaction] — creating an activity
/// does NOT touch pocket balances or create financial records.
class CalendarActivity {
  final String id;
  final String userId;
  final String title;

  /// Date of the activity stored as ISO 8601 date string (YYYY-MM-DD).
  final String activityDate;

  /// Optional time stored as HH:mm (24-hour).
  final String? activityTime;

  /// Optional informational budget. Does NOT affect pocket balances.
  final double? budget;

  final String? note;

  // ── Recurrence ────────────────────────────────────────────────────────────
  final RecurrenceRule? recurrenceRule;

  /// UUID shared by all occurrences in the same recurring series.
  final String? seriesId;

  /// 0-based position within the series.
  final int seriesPosition;

  /// True when this occurrence was individually edited or skipped.
  final bool isSeriesException;

  // ── Status ────────────────────────────────────────────────────────────────
  final ActivityStatus status;

  // ── Reminder config ───────────────────────────────────────────────────────
  final bool reminderEnabled;

  /// JSON-encoded per-activity reminder overrides. Null = use global defaults.
  final String? reminderOverrides;

  // ── Follow-up tracking ────────────────────────────────────────────────────
  final DateTime? reviewedAt;

  /// JSON-encoded list of associated transaction IDs (optional link).
  final String? associatedTransactionIds;

  // ── Sync / audit ──────────────────────────────────────────────────────────
  final String syncStatus;
  final int version;
  final bool isDeleted;
  final DateTime createdAt;
  final DateTime updatedAt;

  const CalendarActivity({
    required this.id,
    required this.userId,
    required this.title,
    required this.activityDate,
    this.activityTime,
    this.budget,
    this.note,
    this.recurrenceRule,
    this.seriesId,
    this.seriesPosition = 0,
    this.isSeriesException = false,
    this.status = ActivityStatus.upcoming,
    this.reminderEnabled = true,
    this.reminderOverrides,
    this.reviewedAt,
    this.associatedTransactionIds,
    this.syncStatus = 'pending',
    this.version = 1,
    this.isDeleted = false,
    required this.createdAt,
    required this.updatedAt,
  });

  // ── Computed helpers ──────────────────────────────────────────────────────

  /// Parses [activityDate] into a local-midnight DateTime.
  DateTime get date {
    final parts = activityDate.split('-');
    if (parts.length == 3) {
      return DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
      );
    }
    return DateTime.tryParse(activityDate) ?? DateTime.now();
  }

  /// Parses [activityTime] into a [TimeOfDay], or null if not set.
  TimeOfDay? get timeOfDay {
    if (activityTime == null) return null;
    final parts = activityTime!.split(':');
    if (parts.length >= 2) {
      return TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 0,
        minute: int.tryParse(parts[1]) ?? 0,
      );
    }
    return null;
  }

  bool get isRecurring => recurrenceRule != null && seriesId != null;

  List<String> get linkedTransactionIds {
    if (associatedTransactionIds == null ||
        associatedTransactionIds!.isEmpty) {
      return [];
    }
    try {
      return (jsonDecode(associatedTransactionIds!) as List<dynamic>)
          .map((e) => e.toString())
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ── Serialization ─────────────────────────────────────────────────────────

  Map<String, dynamic> toMap() => {
    'id': id,
    'user_id': userId,
    'title': title,
    'activity_date': activityDate,
    'activity_time': activityTime,
    'budget': budget,
    'note': note,
    'recurrence_rule': recurrenceRule?.encode(),
    'series_id': seriesId,
    'series_position': seriesPosition,
    'is_series_exception': isSeriesException ? 1 : 0,
    'status': status.value,
    'reminder_enabled': reminderEnabled ? 1 : 0,
    'reminder_overrides': reminderOverrides,
    'reviewed_at': reviewedAt?.toIso8601String(),
    'associated_transaction_ids': associatedTransactionIds,
    'sync_status': syncStatus,
    'version': version,
    'is_deleted': isDeleted ? 1 : 0,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory CalendarActivity.fromMap(Map<String, dynamic> map) {
    DateTime parseTs(dynamic v) {
      if (v == null) return DateTime.now();
      return DateTime.tryParse(v.toString()) ?? DateTime.now();
    }

    return CalendarActivity(
      id: map['id'] as String,
      userId: (map['user_id'] as String?) ?? '',
      title: (map['title'] as String?) ?? '',
      activityDate: (map['activity_date'] as String?) ?? '',
      activityTime: map['activity_time'] as String?,
      budget:
          map['budget'] != null ? (map['budget'] as num).toDouble() : null,
      note: map['note'] as String?,
      recurrenceRule:
          RecurrenceRule.decode(map['recurrence_rule'] as String?),
      seriesId: map['series_id'] as String?,
      seriesPosition: (map['series_position'] as int?) ?? 0,
      isSeriesException: (map['is_series_exception'] as int?) == 1,
      status: ActivityStatusX.fromString(
        (map['status'] as String?) ?? 'upcoming',
      ),
      reminderEnabled: (map['reminder_enabled'] as int?) != 0,
      reminderOverrides: map['reminder_overrides'] as String?,
      reviewedAt:
          map['reviewed_at'] != null ? parseTs(map['reviewed_at']) : null,
      associatedTransactionIds:
          map['associated_transaction_ids'] as String?,
      syncStatus: (map['sync_status'] as String?) ?? 'pending',
      version: (map['version'] as int?) ?? 1,
      isDeleted: (map['is_deleted'] as int?) == 1,
      createdAt: parseTs(map['created_at']),
      updatedAt: parseTs(map['updated_at']),
    );
  }

  CalendarActivity copyWith({
    String? id,
    String? userId,
    String? title,
    String? activityDate,
    Object? activityTime = _kSentinel,
    Object? budget = _kSentinel,
    Object? note = _kSentinel,
    Object? recurrenceRule = _kSentinel,
    Object? seriesId = _kSentinel,
    int? seriesPosition,
    bool? isSeriesException,
    ActivityStatus? status,
    bool? reminderEnabled,
    Object? reminderOverrides = _kSentinel,
    Object? reviewedAt = _kSentinel,
    Object? associatedTransactionIds = _kSentinel,
    String? syncStatus,
    int? version,
    bool? isDeleted,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CalendarActivity(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      activityDate: activityDate ?? this.activityDate,
      activityTime: activityTime == _kSentinel
          ? this.activityTime
          : activityTime as String?,
      budget: budget == _kSentinel ? this.budget : budget as double?,
      note: note == _kSentinel ? this.note : note as String?,
      recurrenceRule: recurrenceRule == _kSentinel
          ? this.recurrenceRule
          : recurrenceRule as RecurrenceRule?,
      seriesId:
          seriesId == _kSentinel ? this.seriesId : seriesId as String?,
      seriesPosition: seriesPosition ?? this.seriesPosition,
      isSeriesException: isSeriesException ?? this.isSeriesException,
      status: status ?? this.status,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderOverrides: reminderOverrides == _kSentinel
          ? this.reminderOverrides
          : reminderOverrides as String?,
      reviewedAt: reviewedAt == _kSentinel
          ? this.reviewedAt
          : reviewedAt as DateTime?,
      associatedTransactionIds: associatedTransactionIds == _kSentinel
          ? this.associatedTransactionIds
          : associatedTransactionIds as String?,
      syncStatus: syncStatus ?? this.syncStatus,
      version: version ?? this.version,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

const Object _kSentinel = Object();
