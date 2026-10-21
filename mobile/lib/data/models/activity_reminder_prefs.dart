/// Global and per-activity reminder preferences for calendar follow-ups.
class ActivityReminderPrefs {
  final String userId;

  /// Master switch. When false, no follow-up reminders fire for this user.
  final bool remindersEnabled;

  // ── Untimed activities ────────────────────────────────────────────────────
  /// Hour (0–23) of the next-morning follow-up for untimed activities.
  final int untimedFollowupHour;

  /// Minute (0–59) of the next-morning follow-up.
  final int untimedFollowupMinute;

  // ── Timed activities ─────────────────────────────────────────────────────
  /// Strategy for follow-ups after timed activities.
  /// 'next_morning' (default) = same as untimed, fires next morning.
  /// 'fixed_delay'            = fires [timedFixedDelayMinutes] after event time.
  final String timedDelayStrategy;

  /// Delay in minutes used when [timedDelayStrategy] == 'fixed_delay'.
  final int timedFixedDelayMinutes;

  // ── Snooze ────────────────────────────────────────────────────────────────
  /// How many minutes to postpone when the user taps "Remind me later".
  final int snoozeMinutes;

  final DateTime updatedAt;

  const ActivityReminderPrefs({
    required this.userId,
    this.remindersEnabled = true,
    this.untimedFollowupHour = 8,
    this.untimedFollowupMinute = 0,
    this.timedDelayStrategy = 'next_morning',
    this.timedFixedDelayMinutes = 0,
    this.snoozeMinutes = 60,
    required this.updatedAt,
  });

  static ActivityReminderPrefs defaultsFor(String userId) {
    return ActivityReminderPrefs(
      userId: userId,
      updatedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'user_id': userId,
    'reminders_enabled': remindersEnabled ? 1 : 0,
    'untimed_followup_hour': untimedFollowupHour,
    'untimed_followup_minute': untimedFollowupMinute,
    'timed_delay_strategy': timedDelayStrategy,
    'timed_fixed_delay_minutes': timedFixedDelayMinutes,
    'snooze_minutes': snoozeMinutes,
    'updated_at': updatedAt.toIso8601String(),
  };

  factory ActivityReminderPrefs.fromMap(Map<String, dynamic> map) {
    return ActivityReminderPrefs(
      userId: map['user_id'] as String? ?? '',
      remindersEnabled: (map['reminders_enabled'] as int?) != 0,
      untimedFollowupHour: (map['untimed_followup_hour'] as int?) ?? 8,
      untimedFollowupMinute: (map['untimed_followup_minute'] as int?) ?? 0,
      timedDelayStrategy:
          (map['timed_delay_strategy'] as String?) ?? 'next_morning',
      timedFixedDelayMinutes:
          (map['timed_fixed_delay_minutes'] as int?) ?? 0,
      snoozeMinutes: (map['snooze_minutes'] as int?) ?? 60,
      updatedAt: DateTime.tryParse(
            (map['updated_at'] as String?) ?? '',
          ) ??
          DateTime.now(),
    );
  }

  ActivityReminderPrefs copyWith({
    bool? remindersEnabled,
    int? untimedFollowupHour,
    int? untimedFollowupMinute,
    String? timedDelayStrategy,
    int? timedFixedDelayMinutes,
    int? snoozeMinutes,
    DateTime? updatedAt,
  }) {
    return ActivityReminderPrefs(
      userId: userId,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      untimedFollowupHour: untimedFollowupHour ?? this.untimedFollowupHour,
      untimedFollowupMinute:
          untimedFollowupMinute ?? this.untimedFollowupMinute,
      timedDelayStrategy: timedDelayStrategy ?? this.timedDelayStrategy,
      timedFixedDelayMinutes:
          timedFixedDelayMinutes ?? this.timedFixedDelayMinutes,
      snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
}

/// State record for a single scheduled follow-up notification.
class ActivityReminderState {
  final String id;
  final String activityId;
  final String followUpStage;
  final DateTime scheduledFor;
  final String? notificationId;
  final String idempotencyKey;

  /// 'scheduled' | 'delivered' | 'snoozed' | 'cancelled'
  final String status;

  final DateTime? snoozedUntil;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ActivityReminderState({
    required this.id,
    required this.activityId,
    this.followUpStage = 'post_activity',
    required this.scheduledFor,
    this.notificationId,
    required this.idempotencyKey,
    this.status = 'scheduled',
    this.snoozedUntil,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'activity_id': activityId,
    'follow_up_stage': followUpStage,
    'scheduled_for': scheduledFor.toIso8601String(),
    'notification_id': notificationId,
    'idempotency_key': idempotencyKey,
    'status': status,
    'snoozed_until': snoozedUntil?.toIso8601String(),
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory ActivityReminderState.fromMap(Map<String, dynamic> map) {
    DateTime parseTs(dynamic v) =>
        DateTime.tryParse(v?.toString() ?? '') ?? DateTime.now();

    return ActivityReminderState(
      id: map['id'] as String,
      activityId: map['activity_id'] as String,
      followUpStage:
          (map['follow_up_stage'] as String?) ?? 'post_activity',
      scheduledFor: parseTs(map['scheduled_for']),
      notificationId: map['notification_id'] as String?,
      idempotencyKey: map['idempotency_key'] as String,
      status: (map['status'] as String?) ?? 'scheduled',
      snoozedUntil:
          map['snoozed_until'] != null
              ? parseTs(map['snoozed_until'])
              : null,
      createdAt: parseTs(map['created_at']),
      updatedAt: parseTs(map['updated_at']),
    );
  }

  ActivityReminderState copyWith({
    String? status,
    DateTime? snoozedUntil,
    String? notificationId,
  }) {
    return ActivityReminderState(
      id: id,
      activityId: activityId,
      followUpStage: followUpStage,
      scheduledFor: scheduledFor,
      notificationId: notificationId ?? this.notificationId,
      idempotencyKey: idempotencyKey,
      status: status ?? this.status,
      snoozedUntil: snoozedUntil ?? this.snoozedUntil,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}
