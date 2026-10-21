enum RecurringFrequency { daily, weekly, monthly }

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
  });

  factory RecurringTransaction.fromJson(Map<String, dynamic> json) {
    return RecurringTransaction(
      id: json['id'] as String,
      title: json['title'] as String,
      amount: (json['amount'] as num).toDouble(),
      type: json['type'] as String,
      category: json['category'] as String,
      frequency: _frequencyFromString(json['frequency'] as String? ?? 'monthly'),
      startDate: DateTime.parse(json['start_date'] as String),
      nextExecutionDate: DateTime.parse(json['next_execution_date'] as String),
      isActive: json['is_active'] as bool? ?? true,
      description: json['description'] as String?,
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

  /// Compute the next execution date after the current one.
  DateTime computeNextDate() {
    final base = nextExecutionDate;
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
