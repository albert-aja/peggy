import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/subpocket.dart';
import 'package:peggy/domain/models/pocket_allocation_summary.dart';

/// Pure domain entity representing a main financial Pocket/Wallet.
class PocketEntity {
  final String id;
  final String name;
  final double balance; // Actual physical account balance in bank or wallet
  final PocketType type;
  final String? institutionId;
  final String currency;
  final List<SubpocketEntity> subpockets;

  const PocketEntity({
    required this.id,
    required this.name,
    required this.balance,
    required this.type,
    this.institutionId,
    this.currency = 'IDR',
    this.subpockets = const [],
  });

  /// Business rules & financial allocation metrics
  double get actualBalance => balance;

  double get totalAllocated =>
      subpockets.fold(0.0, (sum, sub) => sum + sub.balance);

  double get unallocatedBalance => balance - totalAllocated;

  bool get hasOverallocatedSubpockets => totalAllocated > balance;

  bool get isOverallocated => totalAllocated > balance;

  double get overallocatedAmount =>
      isOverallocated ? (totalAllocated - balance) : 0.0;

  double get totalReservedBills => subpockets
      .where((s) => s.isReservation)
      .fold(0.0, (sum, s) => sum + s.balance);

  double get totalSavingsAndGoals => subpockets
      .where((s) => s.isSavingsOrGoal)
      .fold(0.0, (sum, s) => sum + s.balance);

  double get totalFlexibleSpending => subpockets
      .where((s) => s.isFlexibleSpending)
      .fold(0.0, (sum, s) => sum + s.balance);

  double get availableToSpend =>
      (balance - totalReservedBills - totalSavingsAndGoals).clamp(0.0, double.infinity);

  PocketAllocationSummary toSummary() {
    return PocketAllocationSummary.calculate(
      actualBalance: balance,
      subpockets: subpockets.map((s) => s.toModel()).toList(),
    );
  }

  Pocket toModel() {
    return Pocket(
      id: id,
      name: name,
      balance: balance,
      type: type,
      institutionId: institutionId,
      currency: currency,
    );
  }

  factory PocketEntity.fromModel(Pocket model, {List<SubpocketEntity> subpockets = const []}) {
    return PocketEntity(
      id: model.id,
      name: model.name,
      balance: model.balance,
      type: model.type,
      institutionId: model.institutionId,
      currency: model.currency,
      subpockets: subpockets,
    );
  }

  PocketEntity copyWith({
    String? id,
    String? name,
    double? balance,
    PocketType? type,
    String? institutionId,
    String? currency,
    List<SubpocketEntity>? subpockets,
  }) {
    return PocketEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      balance: balance ?? this.balance,
      type: type ?? this.type,
      institutionId: institutionId ?? this.institutionId,
      currency: currency ?? this.currency,
      subpockets: subpockets ?? this.subpockets,
    );
  }
}

/// Pure domain entity representing a subpocket envelope or saving goal.
class SubpocketEntity {
  final String id;
  final String pocketId;
  final String name;
  final double balance;
  final double targetAmount;
  final SubpocketType type;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const SubpocketEntity({
    required this.id,
    required this.pocketId,
    required this.name,
    required this.balance,
    this.targetAmount = 0.0,
    this.type = SubpocketType.spending,
    this.createdAt,
    this.updatedAt,
  });

  /// Business rules
  bool get isReservation => type == SubpocketType.bill;
  bool get isSavingsOrGoal => type == SubpocketType.savings || type == SubpocketType.goal;
  bool get isFlexibleSpending => type == SubpocketType.spending || type == SubpocketType.other;

  double get progressPercentage {
    if (targetAmount <= 0) return 0.0;
    return (balance / targetAmount).clamp(0.0, 1.0);
  }

  bool get isTargetReached =>
      targetAmount > 0 && balance >= targetAmount;

  double get remainingToTarget =>
      targetAmount > 0 ? (targetAmount - balance).clamp(0.0, double.infinity) : 0.0;

  Subpocket toModel() {
    return Subpocket(
      id: id,
      pocketId: pocketId,
      name: name,
      balance: balance,
      targetAmount: targetAmount,
      type: type,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory SubpocketEntity.fromModel(Subpocket model) {
    return SubpocketEntity(
      id: model.id,
      pocketId: model.pocketId,
      name: model.name,
      balance: model.balance,
      targetAmount: model.targetAmount,
      type: model.type,
      createdAt: model.createdAt,
      updatedAt: model.updatedAt,
    );
  }

  SubpocketEntity copyWith({
    String? id,
    String? pocketId,
    String? name,
    double? balance,
    double? targetAmount,
    SubpocketType? type,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SubpocketEntity(
      id: id ?? this.id,
      pocketId: pocketId ?? this.pocketId,
      name: name ?? this.name,
      balance: balance ?? this.balance,
      targetAmount: targetAmount ?? this.targetAmount,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
