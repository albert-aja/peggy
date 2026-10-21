import 'package:flutter/foundation.dart';

/// Represents a liquidity shortfall or deficit alert detected along the projected cashflow timeline.
class CashCrunchAlert {
  final DateTime date;
  final String obligationTitle;
  final double obligationAmount;
  final double projectedBalanceAtDate;
  final double shortfallAmount;
  final String message;
  final String recommendedAction;

  const CashCrunchAlert({
    required this.date,
    required this.obligationTitle,
    required this.obligationAmount,
    required this.projectedBalanceAtDate,
    required this.shortfallAmount,
    required this.message,
    required this.recommendedAction,
  });
}

/// Monthly cash-flow forecast and liquidity planning model.
///
/// Keeps planned obligations separate from actual money while projecting
/// future liquidity, safety buffers, and detecting potential cash crunches.
@immutable
class CashFlowSummary {
  final DateTime periodMonth;

  /// Verified, actual liquid money in active pockets right now.
  final double currentLiquidBalance;

  /// Upcoming expected inflows in this month (e.g. salary, deposit maturity).
  final double expectedInflows;

  /// Upcoming expected outflows in this month (e.g. bills, subscriptions, credit cards).
  final double expectedOutflows;

  /// Inflows in this month that have already been settled and recorded into transactions.
  final double fulfilledInflows;

  /// Outflows in this month that have already been settled and recorded into transactions.
  final double fulfilledOutflows;

  /// Net projected change across the upcoming events (Inflow - Outflow).
  final double netProjectedCashFlow;

  /// Projected ending balance at end of month (Current Liquid + Net Projected).
  final double projectedEndingBalance;

  /// Liquid safety buffer: actual cash available to safely spend today without
  /// jeopardizing upcoming bills due before the next expected salary/inflow event.
  final double safeToSpend;

  /// Cash crunch warnings when planned outflows cause cash balance to dip into negative
  /// before the next planned salary/inflow arrives.
  final List<CashCrunchAlert> cashCrunchAlerts;

  const CashFlowSummary({
    required this.periodMonth,
    required this.currentLiquidBalance,
    required this.expectedInflows,
    required this.expectedOutflows,
    this.fulfilledInflows = 0.0,
    this.fulfilledOutflows = 0.0,
    required this.netProjectedCashFlow,
    required this.projectedEndingBalance,
    required this.safeToSpend,
    this.cashCrunchAlerts = const [],
  });

  bool get hasCashCrunch => cashCrunchAlerts.isNotEmpty;

  CashCrunchAlert? get mostUrgentAlert =>
      cashCrunchAlerts.isNotEmpty ? cashCrunchAlerts.first : null;
}
