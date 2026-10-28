import 'package:flutter/material.dart';
import 'package:peggy/data/models/calendar_activity.dart';

/// Categories of financial obligations supported in Peggy.
enum ObligationType {
  recurringBill,
  subscription,
  salary,
  creditCardDue,
  depositMaturity,
  custom,
}

extension ObligationTypeX on ObligationType {
  String get value {
    switch (this) {
      case ObligationType.recurringBill:
        return 'recurring_bill';
      case ObligationType.subscription:
        return 'subscription';
      case ObligationType.salary:
        return 'salary';
      case ObligationType.creditCardDue:
        return 'credit_card_due';
      case ObligationType.depositMaturity:
        return 'deposit_maturity';
      case ObligationType.custom:
        return 'custom';
    }
  }

  String get label {
    switch (this) {
      case ObligationType.recurringBill:
        return 'Recurring Bill';
      case ObligationType.subscription:
        return 'Subscription';
      case ObligationType.salary:
        return 'Expected Salary';
      case ObligationType.creditCardDue:
        return 'Credit Card Due';
      case ObligationType.depositMaturity:
        return 'Deposit Maturity';
      case ObligationType.custom:
        return 'Custom Obligation';
    }
  }

  IconData get icon {
    switch (this) {
      case ObligationType.recurringBill:
        return Icons.receipt_long;
      case ObligationType.subscription:
        return Icons.subscriptions_outlined;
      case ObligationType.salary:
        return Icons.payments_outlined;
      case ObligationType.creditCardDue:
        return Icons.credit_card;
      case ObligationType.depositMaturity:
        return Icons.account_balance;
      case ObligationType.custom:
        return Icons.event_note;
    }
  }

  Color get color {
    switch (this) {
      case ObligationType.recurringBill:
        return const Color(0xFFEF4444); // Red
      case ObligationType.subscription:
        return const Color(0xFF8B5CF6); // Violet
      case ObligationType.salary:
        return const Color(0xFF10B981); // Emerald
      case ObligationType.creditCardDue:
        return const Color(0xFFF59E0B); // Amber
      case ObligationType.depositMaturity:
        return const Color(0xFF06B6D4); // Cyan
      case ObligationType.custom:
        return const Color(0xFF64748B); // Slate
    }
  }

  ObligationDirection get defaultDirection {
    switch (this) {
      case ObligationType.salary:
      case ObligationType.depositMaturity:
        return ObligationDirection.inflow;
      case ObligationType.recurringBill:
      case ObligationType.subscription:
      case ObligationType.creditCardDue:
      case ObligationType.custom:
        return ObligationDirection.outflow;
    }
  }

  static ObligationType fromString(String s) {
    switch (s.toLowerCase()) {
      case 'recurring_bill':
      case 'bill':
        return ObligationType.recurringBill;
      case 'subscription':
        return ObligationType.subscription;
      case 'salary':
      case 'income':
        return ObligationType.salary;
      case 'credit_card_due':
      case 'credit_card':
        return ObligationType.creditCardDue;
      case 'deposit_maturity':
      case 'deposit':
        return ObligationType.depositMaturity;
      default:
        return ObligationType.custom;
    }
  }
}

/// Cashflow direction of the financial obligation.
enum ObligationDirection {
  inflow,
  outflow,
}

extension ObligationDirectionX on ObligationDirection {
  String get value => name;

  static ObligationDirection fromString(String s) {
    return s.toLowerCase() == 'inflow'
        ? ObligationDirection.inflow
        : ObligationDirection.outflow;
  }
}

/// Status of the obligation.
enum ObligationStatus {
  pending,
  dueToday,
  overdue,
  fulfilled,
  skipped,
  cancelled,
  snoozed,
  paused,
  expired,
}

extension ObligationStatusX on ObligationStatus {
  String get value => name;

  static ObligationStatus fromString(String s) {
    switch (s.toLowerCase()) {
      case 'duetoday':
      case 'due_today':
        return ObligationStatus.dueToday;
      case 'overdue':
        return ObligationStatus.overdue;
      case 'fulfilled':
      case 'paid':
      case 'received':
        return ObligationStatus.fulfilled;
      case 'skipped':
        return ObligationStatus.skipped;
      case 'cancelled':
        return ObligationStatus.cancelled;
      case 'snoozed':
        return ObligationStatus.snoozed;
      case 'paused':
        return ObligationStatus.paused;
      case 'expired':
        return ObligationStatus.expired;
      default:
        return ObligationStatus.pending;
    }
  }
}

/// A planned financial event (bill, subscription, salary, credit card, deposit maturity).
///
/// **CRITICAL ACCOUNTING INVARIANT**:
/// Planned obligations are stored completely separately from completed [Transaction]s.
/// They do NOT alter pocket balances or count expected money as actual liquid cash.
/// They are converted to real transactions only when explicitly fulfilled.
class FinancialObligation {
  final String id;
  final String userId;
  final String title;
  final ObligationType type;
  final ObligationDirection direction;
  final double amount;

  /// ISO 8601 date string (YYYY-MM-DD).
  final String dueDate;

  /// Optional time of day in HH:mm.
  final String? dueTime;

  /// Optional target pocket (for salary/deposit) or source pocket (for bills/credit cards).
  final int? pocketId;
  final String? pocketName;

  final String category;
  final String? institutionName;

  /// If true, amount is an estimate (e.g. variable utility bills).
  final bool isEstimated;

  final RecurrenceRule? recurrenceRule;
  final String? seriesId;
  final int seriesPosition;
  final bool isSeriesException;

  final ObligationStatus status;

  /// ID of the actual [Transaction] created in Peggy when fulfilled.
  final String? linkedTransactionId;
  final DateTime? fulfilledAt;

  final int reminderDaysBefore;
  final String? notes;

  /// Original due date (YYYY-MM-DD) if this obligation occurrence was snoozed.
  final String? originalDueDate;

  final DateTime createdAt;
  final DateTime updatedAt;

  const FinancialObligation({
    required this.id,
    required this.userId,
    required this.title,
    required this.type,
    required this.direction,
    required this.amount,
    required this.dueDate,
    this.dueTime,
    this.pocketId,
    this.pocketName,
    this.category = 'general',
    this.institutionName,
    this.isEstimated = false,
    this.recurrenceRule,
    this.seriesId,
    this.seriesPosition = 0,
    this.isSeriesException = false,
    this.status = ObligationStatus.pending,
    this.linkedTransactionId,
    this.fulfilledAt,
    this.reminderDaysBefore = 1,
    this.notes,
    this.originalDueDate,
    required this.createdAt,
    required this.updatedAt,
  });

  // ── Computed Helpers ──────────────────────────────────────────────────────

  DateTime get date {
    final parts = dueDate.split('-');
    if (parts.length == 3) {
      return DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
      );
    }
    return DateTime.tryParse(dueDate) ?? DateTime.now();
  }

  bool get isInflow => direction == ObligationDirection.inflow;
  bool get isOutflow => direction == ObligationDirection.outflow;

  /// Positive for inflow (+), negative for outflow (-).
  double get signedAmount => isInflow ? amount : -amount;

  bool get isFulfilled => status == ObligationStatus.fulfilled;
  bool get isSkipped => status == ObligationStatus.skipped ||
      status == ObligationStatus.paused || status == ObligationStatus.expired;
  bool get isCancelled => status == ObligationStatus.cancelled;
  bool get isSnoozed => status == ObligationStatus.snoozed || originalDueDate != null;
  bool get isRecurring => recurrenceRule != null;

  /// Evaluates whether the obligation is overdue relative to a target date.
  bool isOverdueAt(DateTime targetDate) {
    if (isFulfilled || isSkipped || isCancelled) return false;
    final targetDay = DateTime(targetDate.year, targetDate.month, targetDate.day);
    final dueDay = DateTime(date.year, date.month, date.day);
    return dueDay.isBefore(targetDay);
  }

  /// Evaluates whether the obligation is due today relative to target date.
  bool isDueOn(DateTime targetDate) {
    return date.year == targetDate.year &&
        date.month == targetDate.month &&
        date.day == targetDate.day;
  }

  // ── Serialization ─────────────────────────────────────────────────────────

  Map<String, dynamic> toMap() => {
    'id': id,
    'user_id': userId,
    'title': title,
    'type': type.value,
    'direction': direction.value,
    'amount': amount,
    'due_date': dueDate,
    'due_time': dueTime,
    'pocket_id': pocketId,
    'pocket_name': pocketName,
    'category': category,
    'institution_name': institutionName,
    'is_estimated': isEstimated ? 1 : 0,
    'recurrence_rule': recurrenceRule?.encode(),
    'series_id': seriesId,
    'series_position': seriesPosition,
    'is_series_exception': isSeriesException ? 1 : 0,
    'status': status.value,
    'linked_transaction_id': linkedTransactionId,
    'fulfilled_at': fulfilledAt?.toIso8601String(),
    'reminder_days_before': reminderDaysBefore,
    'notes': notes,
    'original_due_date': originalDueDate,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory FinancialObligation.fromMap(Map<String, dynamic> map) {
    DateTime parseTs(dynamic v) {
      if (v == null) return DateTime.now();
      return DateTime.tryParse(v.toString()) ?? DateTime.now();
    }

    final rawType = (map['type'] as String?) ?? 'custom';
    final parsedType = ObligationTypeX.fromString(rawType);

    return FinancialObligation(
      id: map['id'] as String,
      userId: (map['user_id'] as String?) ?? '',
      title: (map['title'] as String?) ?? '',
      type: parsedType,
      direction: map['direction'] != null
          ? ObligationDirectionX.fromString(map['direction'] as String)
          : parsedType.defaultDirection,
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      dueDate: (map['due_date'] as String?) ?? '',
      dueTime: map['due_time'] as String?,
      pocketId: (map['pocket_id'] as num?)?.toInt(),
      pocketName: map['pocket_name'] as String?,
      category: (map['category'] as String?) ?? 'general',
      institutionName: map['institution_name'] as String?,
      isEstimated: (map['is_estimated'] as int?) == 1,
      recurrenceRule: RecurrenceRule.decode(map['recurrence_rule'] as String?),
      seriesId: map['series_id'] as String?,
      seriesPosition: (map['series_position'] as int?) ?? 0,
      isSeriesException: (map['is_series_exception'] as int?) == 1,
      status: ObligationStatusX.fromString((map['status'] as String?) ?? 'pending'),
      linkedTransactionId: map['linked_transaction_id'] as String?,
      fulfilledAt: map['fulfilled_at'] != null ? parseTs(map['fulfilled_at']) : null,
      reminderDaysBefore: (map['reminder_days_before'] as int?) ?? 1,
      notes: map['notes'] as String?,
      originalDueDate: map['original_due_date'] as String?,
      createdAt: parseTs(map['created_at']),
      updatedAt: parseTs(map['updated_at']),
    );
  }

  Map<String, dynamic> toJson() => toMap();
  factory FinancialObligation.fromJson(Map<String, dynamic> json) =>
      FinancialObligation.fromMap(json);

  FinancialObligation copyWith({
    String? id,
    String? userId,
    String? title,
    ObligationType? type,
    ObligationDirection? direction,
    double? amount,
    String? dueDate,
    Object? dueTime = _kSentinel,
    Object? pocketId = _kSentinel,
    Object? pocketName = _kSentinel,
    String? category,
    Object? institutionName = _kSentinel,
    bool? isEstimated,
    Object? recurrenceRule = _kSentinel,
    Object? seriesId = _kSentinel,
    int? seriesPosition,
    bool? isSeriesException,
    ObligationStatus? status,
    Object? linkedTransactionId = _kSentinel,
    Object? fulfilledAt = _kSentinel,
    int? reminderDaysBefore,
    Object? notes = _kSentinel,
    Object? originalDueDate = _kSentinel,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return FinancialObligation(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      type: type ?? this.type,
      direction: direction ?? this.direction,
      amount: amount ?? this.amount,
      dueDate: dueDate ?? this.dueDate,
      dueTime: dueTime == _kSentinel ? this.dueTime : dueTime as String?,
      pocketId: pocketId == _kSentinel ? this.pocketId : pocketId as int?,
      pocketName: pocketName == _kSentinel ? this.pocketName : pocketName as String?,
      category: category ?? this.category,
      institutionName: institutionName == _kSentinel
          ? this.institutionName
          : institutionName as String?,
      isEstimated: isEstimated ?? this.isEstimated,
      recurrenceRule: recurrenceRule == _kSentinel
          ? this.recurrenceRule
          : recurrenceRule as RecurrenceRule?,
      seriesId: seriesId == _kSentinel ? this.seriesId : seriesId as String?,
      seriesPosition: seriesPosition ?? this.seriesPosition,
      isSeriesException: isSeriesException ?? this.isSeriesException,
      status: status ?? this.status,
      linkedTransactionId: linkedTransactionId == _kSentinel
          ? this.linkedTransactionId
          : linkedTransactionId as String?,
      fulfilledAt: fulfilledAt == _kSentinel
          ? this.fulfilledAt
          : fulfilledAt as DateTime?,
      reminderDaysBefore: reminderDaysBefore ?? this.reminderDaysBefore,
      notes: notes == _kSentinel ? this.notes : notes as String?,
      originalDueDate: originalDueDate == _kSentinel
          ? this.originalDueDate
          : originalDueDate as String?,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

const Object _kSentinel = Object();
