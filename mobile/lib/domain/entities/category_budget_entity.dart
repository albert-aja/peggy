enum BudgetStatus { onTrack, warning, exceeded }

/// Domain entity representing a calculated monthly budget report item for a specific category.
class CategoryBudgetReportItem {
  final String categoryId;
  final String categoryName;
  final double monthlyLimit;
  final double actualSpent;
  final double rolloverAmount;
  final double warningThreshold;
  final int totalDaysInMonth;
  final int currentDayOfMonth;

  const CategoryBudgetReportItem({
    required this.categoryId,
    required this.categoryName,
    required this.monthlyLimit,
    required this.actualSpent,
    this.rolloverAmount = 0.0,
    this.warningThreshold = 0.80,
    required this.totalDaysInMonth,
    required this.currentDayOfMonth,
  });

  /// The effective spend limit including any rollover from previous months
  double get effectiveLimit => monthlyLimit + rolloverAmount;

  /// Remaining amount available before exceeding budget
  double get remaining =>
      (effectiveLimit - actualSpent).clamp(0.0, double.infinity);

  /// Overspent amount above the effective limit
  double get overspent =>
      actualSpent > effectiveLimit ? (actualSpent - effectiveLimit) : 0.0;

  /// Utilization ratio [0.0 - 1.0+]
  double get progressRatio =>
      effectiveLimit > 0 ? (actualSpent / effectiveLimit) : 0.0;

  /// Current health status of this budget
  BudgetStatus get status {
    if (actualSpent > effectiveLimit) return BudgetStatus.exceeded;
    if (progressRatio >= warningThreshold) return BudgetStatus.warning;
    return BudgetStatus.onTrack;
  }

  /// Average daily spend so far in this month
  double get dailyBurnRate =>
      currentDayOfMonth > 0 ? (actualSpent / currentDayOfMonth) : 0.0;

  /// Projected total expenditure at month-end based on current burn rate
  double get projectedMonthEnd => dailyBurnRate * totalDaysInMonth;

  /// Estimated days remaining until budget is completely exhausted
  int get daysUntilExhausted {
    if (dailyBurnRate <= 0) return 999;
    return (remaining / dailyBurnRate).floor();
  }

  /// Variance between actual spent and effective limit (negative = savings, positive = overspend)
  double get variance => actualSpent - effectiveLimit;
}

/// Domain summary report for an entire month's budget performance
class CategoryBudgetSummaryReport {
  final DateTime month;
  final List<CategoryBudgetReportItem> items;

  const CategoryBudgetSummaryReport({
    required this.month,
    required this.items,
  });

  double get totalBudget =>
      items.fold(0.0, (sum, i) => sum + i.effectiveLimit);

  double get totalSpent =>
      items.fold(0.0, (sum, i) => sum + i.actualSpent);

  double get totalRemaining =>
      (totalBudget - totalSpent).clamp(0.0, double.infinity);

  double get totalOverspent =>
      items.fold(0.0, (sum, i) => sum + i.overspent);

  double get overallProgressRatio =>
      totalBudget > 0 ? (totalSpent / totalBudget) : 0.0;

  int get exceededCount =>
      items.where((i) => i.status == BudgetStatus.exceeded).length;

  int get warningCount =>
      items.where((i) => i.status == BudgetStatus.warning).length;

  int get onTrackCount =>
      items.where((i) => i.status == BudgetStatus.onTrack).length;
}
