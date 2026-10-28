import 'package:flutter/foundation.dart';

/// The allocation tier / envelope bucket type in a Zero-Base Budget plan.
enum ZeroBaseBucketType {
  /// Non-negotiable recurring bills & obligations (Rent, Electricity, Debt, Wifi, Insurance)
  fixedBill,

  /// Variable daily living expenses by category (Food, Transport, Groceries, Shopping)
  categoryExpense,

  /// Wealth building, emergency cushion & milestone goals (Emergency Fund, Investments, Vacation)
  goalSavings,
}

extension ZeroBaseBucketTypeExtension on ZeroBaseBucketType {
  String get displayName {
    switch (this) {
      case ZeroBaseBucketType.fixedBill:
        return 'Fixed Obligations';
      case ZeroBaseBucketType.categoryExpense:
        return 'Variable Envelopes';
      case ZeroBaseBucketType.goalSavings:
        return 'Goal & Savings';
    }
  }

  String get shortName {
    switch (this) {
      case ZeroBaseBucketType.fixedBill:
        return 'Needs';
      case ZeroBaseBucketType.categoryExpense:
        return 'Wants & Living';
      case ZeroBaseBucketType.goalSavings:
        return 'Savings';
    }
  }
}

/// An individual allocation line item in a Zero-Base Budget plan.
@immutable
class ZeroBaseAllocationItem {
  final String id;
  final String targetId; // categoryId, recurringRuleId, or goalId
  final String name;
  final ZeroBaseBucketType bucketType;
  final double allocatedAmount;
  final String? icon;
  final String? color;
  final String? notes;

  const ZeroBaseAllocationItem({
    required this.id,
    required this.targetId,
    required this.name,
    required this.bucketType,
    required this.allocatedAmount,
    this.icon,
    this.color,
    this.notes,
  });

  ZeroBaseAllocationItem copyWith({
    String? id,
    String? targetId,
    String? name,
    ZeroBaseBucketType? bucketType,
    double? allocatedAmount,
    String? icon,
    String? color,
    String? notes,
  }) {
    return ZeroBaseAllocationItem(
      id: id ?? this.id,
      targetId: targetId ?? this.targetId,
      name: name ?? this.name,
      bucketType: bucketType ?? this.bucketType,
      allocatedAmount: allocatedAmount ?? this.allocatedAmount,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'targetId': targetId,
        'name': name,
        'bucketType': bucketType.name,
        'allocatedAmount': allocatedAmount,
        'icon': icon,
        'color': color,
        'notes': notes,
      };

  factory ZeroBaseAllocationItem.fromJson(Map<String, dynamic> json) {
    return ZeroBaseAllocationItem(
      id: json['id'] as String,
      targetId: json['targetId'] as String,
      name: json['name'] as String,
      bucketType: ZeroBaseBucketType.values.firstWhere(
        (e) => e.name == json['bucketType'],
        orElse: () => ZeroBaseBucketType.categoryExpense,
      ),
      allocatedAmount: (json['allocatedAmount'] as num).toDouble(),
      icon: json['icon'] as String?,
      color: json['color'] as String?,
      notes: json['notes'] as String?,
    );
  }
}

/// A complete Monthly Zero-Base Budget plan ("Envelope Sweep").
///
/// Invariant: Declared Income is fully allocated across Fixed Bills,
/// Variable Category Envelopes, and Goal Envelopes until unallocated reaches Rp 0.
@immutable
class ZeroBaseBudgetPlan {
  final String id;
  final String monthKey; // Format 'yyyy-MM' (e.g. '2026-10')
  final double declaredIncome;
  final String? fundingPocketId;
  final String currency;
  final List<ZeroBaseAllocationItem> allocations;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isApplied;

  const ZeroBaseBudgetPlan({
    required this.id,
    required this.monthKey,
    required this.declaredIncome,
    this.fundingPocketId,
    this.currency = 'IDR',
    required this.allocations,
    required this.createdAt,
    required this.updatedAt,
    this.isApplied = false,
  });

  /// Total allocated across fixed non-negotiable bills & obligations
  double get totalFixedBills => allocations
      .where((a) => a.bucketType == ZeroBaseBucketType.fixedBill)
      .fold(0.0, (sum, a) => sum + a.allocatedAmount);

  /// Total allocated across variable daily living category envelopes
  double get totalCategoryExpenses => allocations
      .where((a) => a.bucketType == ZeroBaseBucketType.categoryExpense)
      .fold(0.0, (sum, a) => sum + a.allocatedAmount);

  /// Total allocated across wealth goals, emergency buffers & savings
  double get totalGoalSavings => allocations
      .where((a) => a.bucketType == ZeroBaseBucketType.goalSavings)
      .fold(0.0, (sum, a) => sum + a.allocatedAmount);

  /// Sum of all allocations across all buckets
  double get totalAllocated =>
      allocations.fold(0.0, (sum, a) => sum + a.allocatedAmount);

  /// Remaining cash awaiting allocation. Exactly 0.0 when zero-base is achieved.
  double get unallocatedCash => declaredIncome - totalAllocated;

  /// True when the Zero-Base invariant is satisfied (|unallocatedCash| < 1.0).
  bool get isZeroBaseAchieved => unallocatedCash.abs() < 1.0;

  /// Percentage of declared income assigned to fixed obligations
  double get fixedBillsPercentage =>
      declaredIncome > 0 ? (totalFixedBills / declaredIncome) * 100 : 0.0;

  /// Percentage of declared income assigned to variable living envelopes
  double get categoryExpensesPercentage =>
      declaredIncome > 0 ? (totalCategoryExpenses / declaredIncome) * 100 : 0.0;

  /// Percentage of declared income assigned to goal envelopes
  double get goalSavingsPercentage =>
      declaredIncome > 0 ? (totalGoalSavings / declaredIncome) * 100 : 0.0;

  /// Percentage of total declared income allocated (target 100%)
  double get allocatedPercentage =>
      declaredIncome > 0 ? (totalAllocated / declaredIncome) * 100 : 0.0;

  ZeroBaseBudgetPlan copyWith({
    String? id,
    String? monthKey,
    double? declaredIncome,
    String? fundingPocketId,
    String? currency,
    List<ZeroBaseAllocationItem>? allocations,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isApplied,
  }) {
    return ZeroBaseBudgetPlan(
      id: id ?? this.id,
      monthKey: monthKey ?? this.monthKey,
      declaredIncome: declaredIncome ?? this.declaredIncome,
      fundingPocketId: fundingPocketId ?? this.fundingPocketId,
      currency: currency ?? this.currency,
      allocations: allocations ?? this.allocations,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isApplied: isApplied ?? this.isApplied,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'monthKey': monthKey,
        'declaredIncome': declaredIncome,
        'fundingPocketId': fundingPocketId,
        'currency': currency,
        'allocations': allocations.map((a) => a.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'isApplied': isApplied,
      };

  factory ZeroBaseBudgetPlan.fromJson(Map<String, dynamic> json) {
    return ZeroBaseBudgetPlan(
      id: json['id'] as String,
      monthKey: json['monthKey'] as String,
      declaredIncome: (json['declaredIncome'] as num).toDouble(),
      fundingPocketId: json['fundingPocketId'] as String?,
      currency: json['currency'] as String? ?? 'IDR',
      allocations: (json['allocations'] as List<dynamic>)
          .map((a) => ZeroBaseAllocationItem.fromJson(a as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      isApplied: json['isApplied'] as bool? ?? false,
    );
  }
}
