import 'package:intl/intl.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/subpocket.dart';

/// Summarizes allocation and reservation tracking for a Pocket.
///
/// Distinguishes the actual bank/account balance from unallocated cash,
/// committed bill reservations, goal savings, and available-to-spend estimates.
class PocketAllocationSummary {
  final double actualBalance;
  final double totalAllocated;
  final double unallocatedBalance;
  final double totalReservedBills;
  final double totalSavingsAndGoals;
  final double totalFlexibleSpending;
  final double availableToSpend;
  final bool isOverallocated;
  final double overallocatedAmount;
  final int totalEnvelopesCount;
  final int reservedBillsCount;
  final int savingsAndGoalsCount;
  final int flexibleSpendingCount;
  final List<Subpocket> subpockets;

  const PocketAllocationSummary({
    required this.actualBalance,
    required this.totalAllocated,
    required this.unallocatedBalance,
    required this.totalReservedBills,
    required this.totalSavingsAndGoals,
    required this.totalFlexibleSpending,
    required this.availableToSpend,
    required this.isOverallocated,
    required this.overallocatedAmount,
    this.totalEnvelopesCount = 0,
    this.reservedBillsCount = 0,
    this.savingsAndGoalsCount = 0,
    this.flexibleSpendingCount = 0,
    this.subpockets = const [],
  });

  factory PocketAllocationSummary.calculate({
    required double actualBalance,
    required List<Subpocket> subpockets,
  }) {
    final active = subpockets.where((s) => s.balance >= 0).toList();
    final totalAllocated = active.fold(0.0, (sum, s) => sum + s.balance);
    final unallocated = actualBalance - totalAllocated;
    final reservedBills = active
        .where((s) => s.isReservation)
        .fold(0.0, (sum, s) => sum + s.balance);
    final savingsGoals = active
        .where((s) => s.isSavingsOrGoal)
        .fold(0.0, (sum, s) => sum + s.balance);
    final flexible = active
        .where((s) => s.isFlexibleSpending)
        .fold(0.0, (sum, s) => sum + s.balance);

    // Available to spend: What can safely be spent without touching committed
    // bill reservations or protected long-term savings goals.
    final rawAvailable = actualBalance - reservedBills - savingsGoals;
    final available = rawAvailable > 0 ? rawAvailable : 0.0;
    final isOver = totalAllocated > actualBalance;

    return PocketAllocationSummary(
      actualBalance: actualBalance,
      totalAllocated: totalAllocated,
      unallocatedBalance: unallocated,
      totalReservedBills: reservedBills,
      totalSavingsAndGoals: savingsGoals,
      totalFlexibleSpending: flexible,
      availableToSpend: available,
      isOverallocated: isOver,
      overallocatedAmount: isOver ? (totalAllocated - actualBalance) : 0.0,
      totalEnvelopesCount: active.length,
      reservedBillsCount: active.where((s) => s.isReservation).length,
      savingsAndGoalsCount: active.where((s) => s.isSavingsOrGoal).length,
      flexibleSpendingCount: active.where((s) => s.isFlexibleSpending).length,
      subpockets: subpockets,
    );
  }

  factory PocketAllocationSummary.fromPocket(Pocket pocket, List<Subpocket> subpockets) {
    return PocketAllocationSummary.calculate(
      actualBalance: pocket.balance,
      subpockets: subpockets,
    );
  }

  /// Helper to format currency values cleanly
  String formatAmount(double amount, String currencySymbol) {
    final formatter = NumberFormat('#,###');
    return '$currencySymbol ${formatter.format(amount)}';
  }

  /// Ratio of actual balance that is allocated (clamped 0.0 to 1.0)
  double get allocatedRatio {
    if (actualBalance <= 0) return 0.0;
    return (totalAllocated / actualBalance).clamp(0.0, 1.0);
  }

  /// Ratio of actual balance that is committed to bills
  double get billsRatio {
    if (actualBalance <= 0) return 0.0;
    return (totalReservedBills / actualBalance).clamp(0.0, 1.0);
  }

  /// Ratio of actual balance that is allocated to savings & goals
  double get savingsRatio {
    if (actualBalance <= 0) return 0.0;
    return (totalSavingsAndGoals / actualBalance).clamp(0.0, 1.0);
  }

  /// Ratio of actual balance that is allocated to flexible spending
  double get flexibleRatio {
    if (actualBalance <= 0) return 0.0;
    return (totalFlexibleSpending / actualBalance).clamp(0.0, 1.0);
  }

  /// Ratio of actual balance that remains unallocated
  double get unallocatedRatio {
    if (actualBalance <= 0) return 0.0;
    if (unallocatedBalance <= 0) return 0.0;
    return (unallocatedBalance / actualBalance).clamp(0.0, 1.0);
  }
}
