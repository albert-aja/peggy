import 'package:intl/intl.dart';

/// Classification of obligations and deductions in the availability waterfall.
enum DeductionType {
  bill,
  savingsReserve,
  goalMilestone,
  debtObligation,
  externalTransfer,
}

/// An itemized deduction entry explaining an obligation or reservation.
class AvailabilityDeductionItem {
  final String id;
  final String title;
  final DeductionType type;
  final double grossAmount;
  final double coveredByEnvelopeAmount;
  final double effectiveDeduction;
  final DateTime? dueDate;
  final String? pocketName;
  final String? category;
  final String? note;

  const AvailabilityDeductionItem({
    required this.id,
    required this.title,
    required this.type,
    required this.grossAmount,
    this.coveredByEnvelopeAmount = 0.0,
    required this.effectiveDeduction,
    this.dueDate,
    this.pocketName,
    this.category,
    this.note,
  });

  String get typeLabel {
    switch (type) {
      case DeductionType.bill:
        return 'Upcoming Bill';
      case DeductionType.savingsReserve:
        return 'Savings Reserve';
      case DeductionType.goalMilestone:
        return 'Goal Lock';
      case DeductionType.debtObligation:
        return 'Credit / Debt';
      case DeductionType.externalTransfer:
        return 'Committed Transfer';
    }
  }

  String formattedEffectiveDeduction(String currencySymbol) {
    final formatter = NumberFormat('#,###');
    return '$currencySymbol ${formatter.format(effectiveDeduction)}';
  }

  String formattedGrossAmount(String currencySymbol) {
    final formatter = NumberFormat('#,###');
    return '$currencySymbol ${formatter.format(grossAmount)}';
  }
}

/// Severity level when testing an intended expense against safe-to-spend.
enum AffordabilityLevel {
  safe,     // Fully within safe-to-spend
  caution,  // Dips into flexible buffer or planned savings
  warning,  // Threatens upcoming bills or creates negative cash availability
}

/// Evaluation result for affordability testing.
class AffordabilityCheckResult {
  final bool canAffordSafely;
  final double requestedAmount;
  final double currentSafeToSpend;
  final double remainingSafeToSpend;
  final AffordabilityLevel level;
  final String message;
  final List<String> warnings;

  const AffordabilityCheckResult({
    required this.canAffordSafely,
    required this.requestedAmount,
    required this.currentSafeToSpend,
    required this.remainingSafeToSpend,
    required this.level,
    required this.message,
    this.warnings = const [],
  });

  String formattedRemaining(String currencySymbol) {
    final formatter = NumberFormat('#,###');
    final absVal = remainingSafeToSpend.abs();
    final sign = remainingSafeToSpend < 0 ? '-' : '';
    return '$sign$currencySymbol ${formatter.format(absVal)}';
  }
}

/// Comprehensive summary calculated by the Money Availability Engine.
///
/// Distinguishes nominal cash balance from committed reservations,
/// bills, debt, and true safe-to-spend purchasing power.
class MoneyAvailabilitySummary {
  final double totalEligibleCash;
  final double totalReservedSavings;
  final double totalReservedBillEnvelopes;
  final double totalUpcomingBills;
  final double overlappingDeduplicationAmount;
  final double netCommittedBills;
  final double totalDebtObligations;
  final double safeToSpend;
  final double safeDailySpendRate;
  final int daysInHorizon;
  final List<AvailabilityDeductionItem> deductions;
  final DateTime calculatedAt;

  const MoneyAvailabilitySummary({
    required this.totalEligibleCash,
    required this.totalReservedSavings,
    required this.totalReservedBillEnvelopes,
    required this.totalUpcomingBills,
    required this.overlappingDeduplicationAmount,
    required this.netCommittedBills,
    required this.totalDebtObligations,
    required this.safeToSpend,
    required this.safeDailySpendRate,
    required this.daysInHorizon,
    required this.deductions,
    required this.calculatedAt,
  });

  bool get isDeficit => safeToSpend < 0;
  double get deficitAmount => isDeficit ? -safeToSpend : 0.0;

  /// Ratio of safe-to-spend relative to total eligible cash (clamped 0.0 - 1.0)
  double get availabilityRatio {
    if (totalEligibleCash <= 0) return 0.0;
    return (safeToSpend / totalEligibleCash).clamp(0.0, 1.0);
  }

  /// Total sum of all committed deductions (Savings + Bills + Debt)
  double get totalCommittedFunds {
    return totalReservedSavings + netCommittedBills + totalDebtObligations;
  }

  String formatCurrency(double amount, String currencySymbol) {
    final formatter = NumberFormat('#,###');
    final absVal = amount.abs();
    final sign = amount < 0 ? '-' : '';
    return '$sign$currencySymbol ${formatter.format(absVal)}';
  }

  /// Empty or fallback state
  factory MoneyAvailabilitySummary.empty() {
    return MoneyAvailabilitySummary(
      totalEligibleCash: 0.0,
      totalReservedSavings: 0.0,
      totalReservedBillEnvelopes: 0.0,
      totalUpcomingBills: 0.0,
      overlappingDeduplicationAmount: 0.0,
      netCommittedBills: 0.0,
      totalDebtObligations: 0.0,
      safeToSpend: 0.0,
      safeDailySpendRate: 0.0,
      daysInHorizon: 30,
      deductions: const [],
      calculatedAt: DateTime.now(),
    );
  }
}
