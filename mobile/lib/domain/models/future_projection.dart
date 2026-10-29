enum ProjectionDataQuality {
  personalized,
  partiallyPersonalized,
  illustrative,
  insufficient,
}

enum ProjectionEventKind { obligation, recurring, plannedPurchase, assumption }

enum AffordabilityStatus {
  affordable,
  dependsOnExpectedIncome,
  notAffordable,
  insufficientData,
}

class FinancialProjectionEvent {
  final String id;
  final String title;
  final DateTime date;
  final double amount;
  final ProjectionEventKind kind;
  final String? pocketId;
  final bool uncertain;
  final bool estimated;

  const FinancialProjectionEvent({
    required this.id,
    required this.title,
    required this.date,
    required this.amount,
    required this.kind,
    this.pocketId,
    this.uncertain = false,
    this.estimated = false,
  });

  bool get isInflow => amount > 0;
}

class ProjectedBalancePoint {
  final DateTime date;
  final double expectedBalance;
  final double balanceWithoutUncertainInflows;

  const ProjectedBalancePoint({
    required this.date,
    required this.expectedBalance,
    required this.balanceWithoutUncertainInflows,
  });
}

class FutureBalanceProjection {
  final DateTime startDate;
  final DateTime targetDate;
  final double startingBalance;
  final double reserve;
  final double expectedBalance;
  final double balanceWithoutUncertainInflows;
  final double expectedInflows;
  final double expectedOutflows;
  final double availableAfterReserve;
  final ProjectionDataQuality dataQuality;
  final List<FinancialProjectionEvent> events;
  final List<ProjectedBalancePoint> timeline;
  final List<String> warnings;

  const FutureBalanceProjection({
    required this.startDate,
    required this.targetDate,
    required this.startingBalance,
    required this.reserve,
    required this.expectedBalance,
    required this.balanceWithoutUncertainInflows,
    required this.expectedInflows,
    required this.expectedOutflows,
    required this.availableAfterReserve,
    required this.dataQuality,
    required this.events,
    required this.timeline,
    required this.warnings,
  });

  AffordabilityStatus assessPurchase(double amount, {DateTime? onDate}) {
    if (dataQuality == ProjectionDataQuality.insufficient ||
        dataQuality == ProjectionDataQuality.illustrative ||
        amount < 0) {
      return AffordabilityStatus.insufficientData;
    }
    final date = onDate ?? targetDate;
    ProjectedBalancePoint? point;
    for (final entry in timeline) {
      if (entry.date.isAfter(date)) break;
      point = entry;
    }
    final expected = point?.expectedBalance ?? startingBalance;
    final certain = point?.balanceWithoutUncertainInflows ?? startingBalance;
    if (certain - amount >= reserve) return AffordabilityStatus.affordable;
    if (expected - amount >= reserve) {
      return AffordabilityStatus.dependsOnExpectedIncome;
    }
    return AffordabilityStatus.notAffordable;
  }
}
