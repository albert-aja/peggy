enum RecurringFrequency { daily, weekly, monthly }

extension RecurringFrequencyX on RecurringFrequency {
  String get label {
    switch (this) {
      case RecurringFrequency.daily:
        return 'Daily';
      case RecurringFrequency.weekly:
        return 'Weekly';
      case RecurringFrequency.monthly:
        return 'Monthly';
    }
  }
}

class RecurringTransaction {
  final String id;
  final String title;
  final double amount;
  final String type; // 'income' or 'expense'
  final String category;
  final RecurringFrequency frequency;
  final DateTime startDate;
  final DateTime nextExecutionDate;
  final bool isActive;
  final String? description;
  final DateTime? snoozedUntil;
  final DateTime? lastSkippedDate;
  final int? pocketId;
  final String? currency;

  const RecurringTransaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.category,
    required this.frequency,
    required this.startDate,
    required this.nextExecutionDate,
    this.isActive = true,
    this.description,
    this.snoozedUntil,
    this.lastSkippedDate,
    this.pocketId,
    this.currency,
  });

  bool get isSnoozed => snoozedUntil != null;

  /// Effective date the rule is scheduled to execute (either snoozed date or regular cadence).
  DateTime get effectiveNextExecutionDate => snoozedUntil ?? nextExecutionDate;

  bool get isDue =>
      isActive && !effectiveNextExecutionDate.isAfter(DateTime.now());

  factory RecurringTransaction.fromJson(Map<String, dynamic> json) {
    return RecurringTransaction(
      id: json['id'] as String,
      title: json['title'] as String,
      amount: (json['amount'] as num).toDouble(),
      type: json['type'] as String,
      category: json['category'] as String,
      frequency: _frequencyFromString(
        json['frequency'] as String? ?? 'monthly',
      ),
      startDate: DateTime.parse(json['start_date'] as String),
      nextExecutionDate: DateTime.parse(json['next_execution_date'] as String),
      isActive: json['is_active'] as bool? ?? true,
      description: json['description'] as String?,
      snoozedUntil: json['snoozed_until'] != null
          ? DateTime.tryParse(json['snoozed_until'] as String)
          : null,
      lastSkippedDate: json['last_skipped_date'] != null
          ? DateTime.tryParse(json['last_skipped_date'] as String)
          : null,
      pocketId: (json['pocket_id'] as num?)?.toInt(),
      currency: json['currency'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'amount': amount,
    'type': type,
    'category': category,
    'frequency': frequency.name,
    'start_date': startDate.toIso8601String(),
    'next_execution_date': nextExecutionDate.toIso8601String(),
    'is_active': isActive,
    'description': description,
    'snoozed_until': snoozedUntil?.toIso8601String(),
    'last_skipped_date': lastSkippedDate?.toIso8601String(),
    if (pocketId != null) 'pocket_id': pocketId,
    if (currency != null) 'currency': currency,
  };

  RecurringTransaction copyWith({
    String? id,
    String? title,
    double? amount,
    String? type,
    String? category,
    RecurringFrequency? frequency,
    DateTime? startDate,
    DateTime? nextExecutionDate,
    bool? isActive,
    String? description,
    DateTime? snoozedUntil,
    bool clearSnooze = false,
    DateTime? lastSkippedDate,
    int? pocketId,
    String? currency,
  }) {
    return RecurringTransaction(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      category: category ?? this.category,
      frequency: frequency ?? this.frequency,
      startDate: startDate ?? this.startDate,
      nextExecutionDate: nextExecutionDate ?? this.nextExecutionDate,
      isActive: isActive ?? this.isActive,
      description: description ?? this.description,
      snoozedUntil: clearSnooze ? null : (snoozedUntil ?? this.snoozedUntil),
      lastSkippedDate: lastSkippedDate ?? this.lastSkippedDate,
      pocketId: pocketId ?? this.pocketId,
      currency: currency ?? this.currency,
    );
  }

  static RecurringFrequency _frequencyFromString(String s) {
    switch (s.toLowerCase()) {
      case 'daily':
        return RecurringFrequency.daily;
      case 'weekly':
        return RecurringFrequency.weekly;
      default:
        return RecurringFrequency.monthly;
    }
  }

  /// Compute the next execution date after the base date (defaults to nextExecutionDate).
  DateTime computeNextDate({DateTime? fromDate}) {
    final base = fromDate ?? nextExecutionDate;
    switch (frequency) {
      case RecurringFrequency.daily:
        return base.add(const Duration(days: 1));
      case RecurringFrequency.weekly:
        return base.add(const Duration(days: 7));
      case RecurringFrequency.monthly:
        // Handle month overflow (e.g. Jan 31 -> Feb 28)
        final next = DateTime(base.year, base.month + 1, 1);
        final lastDay = DateTime(next.year, next.month + 1, 0).day;
        return DateTime(next.year, next.month, base.day.clamp(1, lastDay));
    }
  }
}
