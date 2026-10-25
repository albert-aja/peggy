import 'package:peggy/data/models/recurring_transaction.dart';

/// Pure domain entity representing a recurring transaction scheduler rule.
class RecurringRuleEntity {
  final String id;
  final String title;
  final double amount;
  final String type; // 'income' or 'expense'
  final String category;
  final RecurringFrequency frequency;
  final DateTime startDate;
  final DateTime nextExecutionDate;
  final String? description;
  final bool isActive;
  final DateTime? snoozedUntil;
  final DateTime? lastSkippedDate;

  const RecurringRuleEntity({
    required this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.category,
    required this.frequency,
    required this.startDate,
    required this.nextExecutionDate,
    this.description,
    this.isActive = true,
    this.snoozedUntil,
    this.lastSkippedDate,
  });

  /// Business rules
  bool get isIncome => type == 'income';
  bool get isExpense => type == 'expense';
  bool get isSnoozed => snoozedUntil != null;
  DateTime get effectiveNextExecutionDate => snoozedUntil ?? nextExecutionDate;
  bool get isDue => isActive && !effectiveNextExecutionDate.isAfter(DateTime.now());

  bool isDueWithinHours(int hours) {
    if (!isActive) return false;
    final now = DateTime.now();
    final threshold = now.add(Duration(hours: hours));
    return effectiveNextExecutionDate.isAfter(now) && !effectiveNextExecutionDate.isAfter(threshold);
  }

  RecurringTransaction toModel() {
    return RecurringTransaction(
      id: id,
      title: title,
      amount: amount,
      type: type,
      category: category,
      frequency: frequency,
      startDate: startDate,
      nextExecutionDate: nextExecutionDate,
      description: description,
      isActive: isActive,
      snoozedUntil: snoozedUntil,
      lastSkippedDate: lastSkippedDate,
    );
  }

  factory RecurringRuleEntity.fromModel(RecurringTransaction model) {
    return RecurringRuleEntity(
      id: model.id,
      title: model.title,
      amount: model.amount,
      type: model.type,
      category: model.category,
      frequency: model.frequency,
      startDate: model.startDate,
      nextExecutionDate: model.nextExecutionDate,
      description: model.description,
      isActive: model.isActive,
      snoozedUntil: model.snoozedUntil,
      lastSkippedDate: model.lastSkippedDate,
    );
  }

  RecurringRuleEntity copyWith({
    String? id,
    String? title,
    double? amount,
    String? type,
    String? category,
    RecurringFrequency? frequency,
    DateTime? startDate,
    DateTime? nextExecutionDate,
    String? description,
    bool? isActive,
    DateTime? snoozedUntil,
    bool clearSnooze = false,
    DateTime? lastSkippedDate,
  }) {
    return RecurringRuleEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      category: category ?? this.category,
      frequency: frequency ?? this.frequency,
      startDate: startDate ?? this.startDate,
      nextExecutionDate: nextExecutionDate ?? this.nextExecutionDate,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
      snoozedUntil: clearSnooze ? null : (snoozedUntil ?? this.snoozedUntil),
      lastSkippedDate: lastSkippedDate ?? this.lastSkippedDate,
    );
  }
}
