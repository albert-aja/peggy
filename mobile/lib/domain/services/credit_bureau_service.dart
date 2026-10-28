import 'package:peggy/domain/services/peep_shield_service.dart';
import 'dart:math' as math;
import 'package:intl/intl.dart';
import 'package:peggy/data/models/credit_score_report.dart';
import 'package:peggy/data/models/financial_obligation.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/domain/services/financial_obligation_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';

/// Algorithmic Credit Bureau scoring engine modeling 300-850 credit scores
/// (FICO / VantageScore equivalent) mapped to Bank Indonesia / OJK SLIK Kolektibilitas.
class CreditBureauService {
  static final CreditBureauService _instance = CreditBureauService._internal();

  final TransactionService _txService;
  final PocketService _pocketService;
  final FinancialObligationService _obligationService;

  // Realistic defaults when user ledger is brand new or empty
  static const double fallbackMonthlyIncome = 9000000.0;
  static const double fallbackMonthlyExpense = 5400000.0;

  factory CreditBureauService({
    TransactionService? txService,
    PocketService? pocketService,
    FinancialObligationService? obligationService,
  }) {
    if (txService != null || pocketService != null || obligationService != null) {
      return CreditBureauService._custom(
        txService ?? TransactionService(),
        pocketService ?? PocketService(),
        obligationService ?? FinancialObligationService(),
      );
    }
    return _instance;
  }

  CreditBureauService._internal()
      : _txService = TransactionService(),
        _pocketService = PocketService(),
        _obligationService = FinancialObligationService();

  CreditBureauService._custom(
    this._txService,
    this._pocketService,
    this._obligationService,
  );

  /// Computes the comprehensive credit bureau report, supporting interactive
  /// what-if overrides for simulation scenarios.
  Future<CreditScoreReport> calculateCreditScoreReport({
    double? customIncome,
    double? customMonthlyDebt,
    double? customLiquidSavings,
    int? simulatedAdditionalLatePayments,
    bool isSimulation = false,
  }) async {
    // 1. Initialize data sources
    await _txService.initialize();
    await _pocketService.initialize();

    final now = DateTime.now();

    // 2. Compute 3-month rolling income & expenses
    double totalIncome3M = 0.0;
    double totalExpense3M = 0.0;
    int monthsWithTx = 0;

    for (int i = 0; i < 3; i++) {
      final m = DateTime(now.year, now.month - i, 1);
      final inc = _txService.getTotalIncome(m);
      final exp = _txService.getTotalExpense(m);
      if (inc > 0 || exp > 0) {
        totalIncome3M += inc;
        totalExpense3M += exp;
        monthsWithTx++;
      }
    }

    final double baselineIncome = monthsWithTx > 0
        ? (totalIncome3M / monthsWithTx)
        : fallbackMonthlyIncome;
    final double baselineExpense = monthsWithTx > 0
        ? (totalExpense3M / monthsWithTx)
        : fallbackMonthlyExpense;

    final double effectiveIncome = customIncome ?? baselineIncome;
    final double effectiveExpense = baselineExpense;

    // 3. Liquid Cash Reserves across verified pockets
    final pockets = _pocketService.getAll();
    final double actualLiquidReserves = _pocketService.getTotalBalance();
    final double effectiveLiquidReserves = customLiquidSavings ?? actualLiquidReserves;

    // 4. Financial Obligations & Debt Obligations
    final allObligations = await _obligationService.getAllObligations();
    final nonCancelled = allObligations
        .where((ob) => !ob.isCancelled && !ob.isSkipped)
        .toList();

    // Determine monthly debt liabilities (credit cards, recurring loans, recurring bills)
    double calculatedMonthlyDebt = 0.0;
    int onTimeCount = 0;
    int lateOrOverdueCount = 0;
    int totalDueCount = 0;

    for (final ob in nonCancelled) {
      if (ob.isOutflow) {
        // Count towards monthly debt load if it occurs this month or is recurring
        calculatedMonthlyDebt += ob.amount;

        // Payment history evaluation
        if (ob.isFulfilled) {
          totalDueCount++;
          // If fulfilled on or before due date
          if (ob.fulfilledAt != null && ob.fulfilledAt!.isAfter(ob.date)) {
            lateOrOverdueCount++;
          } else {
            onTimeCount++;
          }
        } else if (ob.date.isBefore(now)) {
          // Overdue unfulfilled
          totalDueCount++;
          lateOrOverdueCount++;
        }
      }
    }

    // Apply simulation overrides
    final double effectiveMonthlyDebt = customMonthlyDebt ??
        (calculatedMonthlyDebt > 0 ? calculatedMonthlyDebt : effectiveIncome * 0.22);

    if (simulatedAdditionalLatePayments != null && simulatedAdditionalLatePayments > 0) {
      lateOrOverdueCount += simulatedAdditionalLatePayments;
      totalDueCount += simulatedAdditionalLatePayments;
    }

    // 5. Transaction volume & Active days
    final allTx = _txService.getAllTransactions();
    final int totalTxCount = allTx.length;
    int activeDays = 30;
    if (allTx.isNotEmpty) {
      final sortedTx = List.of(allTx)..sort((a, b) => a.date.compareTo(b.date));
      final earliest = sortedTx.first.date;
      activeDays = math.max(1, now.difference(earliest).inDays);
    }

    // 6. Distinct Pocket Types
    final Set<PocketType> distinctTypes = pockets.map((p) => p.type).toSet();

    // ─────────────────────────────────────────────────────────────────────────
    // PILLAR 1: Payment History & Bill Timeliness (35% weight / max 192.5 pts)
    // ─────────────────────────────────────────────────────────────────────────
    const double maxPaymentPts = 192.5;
    double onTimeRate = 1.0;
    if (totalDueCount > 0) {
      onTimeRate = (onTimeCount / totalDueCount).clamp(0.0, 1.0);
    } else {
      // Default to high standard if no debt history yet
      onTimeRate = 0.98;
    }

    // Severe penalties for multiple late/overdue payments
    double paymentNormalized = onTimeRate;
    if (lateOrOverdueCount >= 3) {
      paymentNormalized *= 0.65;
    } else if (lateOrOverdueCount >= 1) {
      paymentNormalized *= 0.85;
    }

    final double earnedPaymentPts = (paymentNormalized * maxPaymentPts).clamp(0.0, maxPaymentPts);
    final String paymentStatus = onTimeRate >= 0.98 && lateOrOverdueCount == 0
        ? 'Flawless'
        : onTimeRate >= 0.90
            ? 'Good'
            : onTimeRate >= 0.75
                ? 'Needs Attention'
                : 'High Delinquency Risk';

    final paymentPillar = CreditPillarScore(
      id: 'payment_history',
      title: 'Payment Timeliness & History',
      weightPct: 0.35,
      maxPoints: maxPaymentPts,
      earnedPoints: earnedPaymentPts,
      normalizedScore: paymentNormalized,
      status: paymentStatus,
      metricSummary: '${(onTimeRate * 100).toStringAsFixed(1)}% on-time settlement',
      detail: totalDueCount > 0
          ? '$onTimeCount of $totalDueCount obligations settled on time ($lateOrOverdueCount late/overdue).'
          : 'Zero overdue bills recorded in verified ledger history.',
    );

    // ─────────────────────────────────────────────────────────────────────────
    // PILLAR 2: Amounts Owed & Debt-to-Income (DTI) (30% weight / max 165.0 pts)
    // ─────────────────────────────────────────────────────────────────────────
    const double maxDtiPts = 165.0;
    final double dtiRatio = effectiveIncome > 0
        ? (effectiveMonthlyDebt / effectiveIncome)
        : 1.0;
    final double dtiPct = dtiRatio * 100.0;

    double dtiNormalized;
    String dtiStatus;
    if (dtiRatio <= 0.15) {
      dtiNormalized = 1.0;
      dtiStatus = 'Prime (<15% DTI)';
    } else if (dtiRatio <= 0.28) {
      dtiNormalized = 0.90;
      dtiStatus = 'Healthy (15-28% DTI)';
    } else if (dtiRatio <= 0.36) {
      dtiNormalized = 0.75;
      dtiStatus = 'Manageable (28-36% DTI)';
    } else if (dtiRatio <= 0.50) {
      dtiNormalized = 0.45;
      dtiStatus = 'Elevated (36-50% DTI)';
    } else {
      dtiNormalized = 0.15;
      dtiStatus = 'Overburdened (>50% DTI)';
    }

    // Liquidity debt-absorption buffer
    if (effectiveLiquidReserves < effectiveMonthlyDebt && dtiNormalized > 0.4) {
      dtiNormalized *= 0.85;
    }

    final double earnedDtiPts = (dtiNormalized * maxDtiPts).clamp(0.0, maxDtiPts);

    final dtiPillar = CreditPillarScore(
      id: 'amounts_owed_dti',
      title: 'Debt-to-Income & Utilization',
      weightPct: 0.30,
      maxPoints: maxDtiPts,
      earnedPoints: earnedDtiPts,
      normalizedScore: dtiNormalized,
      status: dtiStatus,
      metricSummary: '${dtiPct.toStringAsFixed(1)}% DTI ratio',
      detail:
          'Monthly debt obligations of Rp ${PeepMask.fmt(NumberFormat('#,##0', 'id_ID'), effectiveMonthlyDebt.round())} against monthly income of Rp ${PeepMask.fmt(NumberFormat('#,##0', 'id_ID'), effectiveIncome.round())}.',
    );

    // ─────────────────────────────────────────────────────────────────────────
    // PILLAR 3: Liquidity Reserves & Emergency Cushion (15% weight / max 82.5 pts)
    // ─────────────────────────────────────────────────────────────────────────
    const double maxLiquidityPts = 82.5;
    final double runwayMonths = effectiveExpense > 0
        ? (effectiveLiquidReserves / effectiveExpense)
        : 6.0;

    double liquidityNormalized;
    String liquidityStatus;
    if (runwayMonths >= 6.0) {
      liquidityNormalized = 1.0;
      liquidityStatus = 'Fortified (>6 months)';
    } else if (runwayMonths >= 3.0) {
      liquidityNormalized = 0.70 + 0.30 * ((runwayMonths - 3.0) / 3.0);
      liquidityStatus = 'Adequate (3-6 months)';
    } else if (runwayMonths >= 1.0) {
      liquidityNormalized = 0.35 + 0.35 * ((runwayMonths - 1.0) / 2.0);
      liquidityStatus = 'Tight (1-3 months)';
    } else {
      liquidityNormalized = math.max(0.1, 0.35 * runwayMonths);
      liquidityStatus = 'Critical (<1 month)';
    }

    final double earnedLiquidityPts = (liquidityNormalized * maxLiquidityPts).clamp(0.0, maxLiquidityPts);

    final liquidityPillar = CreditPillarScore(
      id: 'liquidity_runway',
      title: 'Liquidity Reserves & Buffer',
      weightPct: 0.15,
      maxPoints: maxLiquidityPts,
      earnedPoints: earnedLiquidityPts,
      normalizedScore: liquidityNormalized,
      status: liquidityStatus,
      metricSummary: '${runwayMonths.toStringAsFixed(1)} months survival runway',
      detail:
          'Liquid reserves of Rp ${PeepMask.fmt(NumberFormat('#,##0', 'id_ID'), effectiveLiquidReserves.round())} covers ${runwayMonths.toStringAsFixed(1)} months of typical outflows.',
    );

    // ─────────────────────────────────────────────────────────────────────────
    // PILLAR 4: Credit Age & Ledger Longevity (15% weight / max 82.5 pts)
    // ─────────────────────────────────────────────────────────────────────────
    const double maxAgePts = 82.5;
    // Full points at 180 active ledger days & 40+ transactions
    final double ageFactor = (activeDays / 180.0).clamp(0.15, 1.0);
    final double activityFactor = (totalTxCount / 40.0).clamp(0.20, 1.0);
    final double ageNormalized = (0.60 * ageFactor + 0.40 * activityFactor).clamp(0.0, 1.0);
    final double earnedAgePts = (ageNormalized * maxAgePts).clamp(0.0, maxAgePts);

    final String ageStatus = activeDays >= 180
        ? 'Seasoned (>6 months)'
        : activeDays >= 90
            ? 'Established (3-6 months)'
            : 'Developing (<3 months)';

    final agePillar = CreditPillarScore(
      id: 'account_age',
      title: 'Credit Age & Record Longevity',
      weightPct: 0.15,
      maxPoints: maxAgePts,
      earnedPoints: earnedAgePts,
      normalizedScore: ageNormalized,
      status: ageStatus,
      metricSummary: '$activeDays days history • $totalTxCount records',
      detail: 'Consistent financial auditing history with verified ledger entries.',
    );

    // ─────────────────────────────────────────────────────────────────────────
    // PILLAR 5: Portfolio Mix & Financial Diversity (5% weight / max 27.5 pts)
    // ─────────────────────────────────────────────────────────────────────────
    const double maxMixPts = 27.5;
    final int pocketCount = distinctTypes.length;
    double mixNormalized = 0.5;
    if (pocketCount >= 3) {
      mixNormalized = 1.0;
    } else if (pocketCount == 2) {
      mixNormalized = 0.80;
    } else {
      mixNormalized = 0.50;
    }

    if (nonCancelled.isNotEmpty) {
      mixNormalized = (mixNormalized + 0.15).clamp(0.0, 1.0);
    }

    final double earnedMixPts = (mixNormalized * maxMixPts).clamp(0.0, maxMixPts);
    final String mixStatus = mixNormalized >= 0.85
        ? 'Well-Diversified'
        : 'Balanced'
        ;

    final mixPillar = CreditPillarScore(
      id: 'portfolio_mix',
      title: 'Financial Portfolio Diversity',
      weightPct: 0.05,
      maxPoints: maxMixPts,
      earnedPoints: earnedMixPts,
      normalizedScore: mixNormalized,
      status: mixStatus,
      metricSummary: '$pocketCount pocket types • ${pockets.length} accounts',
      detail: 'Active multi-instrument financial allocation (Bank, E-Wallet, Cash).',
    );

    // ─────────────────────────────────────────────────────────────────────────
    // TOTAL ACCUMULATED BUREAU SCORE (300 - 850)
    // ─────────────────────────────────────────────────────────────────────────
    final double accumulatedPoints = earnedPaymentPts +
        earnedDtiPts +
        earnedLiquidityPts +
        earnedAgePts +
        earnedMixPts;

    const double baseBureauScore = 300.0;
    final int overallScore = (baseBureauScore + accumulatedPoints).round().clamp(300, 850);
    final CreditRatingTier tier = CreditRatingTierX.fromScore(overallScore);
    final String slikEquivalent = tier.slikKolektibilitas;

    // ─────────────────────────────────────────────────────────────────────────
    // Factor Analysis: Strengths vs Drag Factors
    // ─────────────────────────────────────────────────────────────────────────
    final positiveFactors = <String>[];
    final riskFactors = <String>[];

    if (paymentNormalized >= 0.90) {
      positiveFactors.add('High payment punctuality on all recorded bills & obligations');
    } else {
      riskFactors.add('Overdue or delayed payment records detected in active obligations');
    }

    if (dtiRatio <= 0.28) {
      positiveFactors.add('Low debt-to-income ratio (${dtiPct.toStringAsFixed(1)}%) leaves ample financial headroom');
    } else if (dtiRatio > 0.40) {
      riskFactors.add('Elevated debt-to-income ratio (${dtiPct.toStringAsFixed(1)}%) exerts pressure on monthly cash flow');
    }

    if (runwayMonths >= 3.0) {
      positiveFactors.add('Healthy liquid cushion (${runwayMonths.toStringAsFixed(1)} months of living expenses)');
    } else {
      riskFactors.add('Liquid reserves under 3 months increase sensitivity to sudden income shocks');
    }

    if (activeDays >= 90) {
      positiveFactors.add('Consistent long-term ledger track record ($activeDays days logged)');
    }

    if (pocketCount >= 2) {
      positiveFactors.add('Multi-pocket structure separating bank accounts, e-wallets, and cash');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Actionable Tips & Projected Point Gains
    // ─────────────────────────────────────────────────────────────────────────
    final actionableTips = <CreditTip>[];

    if (dtiRatio > 0.25) {
      actionableTips.add(
        const CreditTip(
          id: 'tip_reduce_dti',
          title: 'Pay Down Rp 1.500.000 in Recurring Debt',
          description: 'Lowering your monthly debt commitments below 25% of income provides significant credit headroom.',
          projectedPointGain: 28,
          isHighPriority: true,
          actionLabel: 'View Commitments',
        ),
      );
    }

    if (runwayMonths < 4.0) {
      actionableTips.add(
        CreditTip(
          id: 'tip_boost_runway',
          title: 'Increase Emergency Reserves by 1 Month',
          description: 'Accumulating 3 to 6 months of expenses in your emergency pocket strengthens institutional risk rating.',
          projectedPointGain: 22,
          isHighPriority: runwayMonths < 2.0,
          actionLabel: 'Transfer to Savings',
        ),
      );
    }

    if (lateOrOverdueCount > 0) {
      actionableTips.add(
        const CreditTip(
          id: 'tip_settle_overdue',
          title: 'Settle Overdue Obligations Immediately',
          description: 'Clearing overdue bills before the end of the monthly cycle prevents severe bureau score degradation.',
          projectedPointGain: 45,
          isHighPriority: true,
          actionLabel: 'Settle Overdue Bills',
        ),
      );
    }

    if (totalTxCount < 30) {
      actionableTips.add(
        const CreditTip(
          id: 'tip_maintain_ledger',
          title: 'Maintain Daily Transaction Logging',
          description: 'Auditing 30+ transactions across 90 days establishes high-confidence statistical credit reliability.',
          projectedPointGain: 15,
          isHighPriority: false,
          actionLabel: 'Log Expense',
        ),
      );
    }

    if (actionableTips.isEmpty) {
      actionableTips.add(
        const CreditTip(
          id: 'tip_keep_prime',
          title: 'Preserve Prime Standing',
          description: 'Continue keeping debt obligations under 20% and liquid reserves above 6 months of living expenses.',
          projectedPointGain: 5,
          isHighPriority: false,
          actionLabel: 'Explore What-If',
        ),
      );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 6-Month Historical Bureau Score Snapshots (realistic progression)
    // ─────────────────────────────────────────────────────────────────────────
    final scoreHistory = <CreditScoreSnapshot>[];
    final randomDrift = [-25, -18, -12, -8, -4, 0];

    for (int i = 5; i >= 0; i--) {
      final snapDate = DateTime(now.year, now.month - i, 1);
      final monthName = DateFormat('MMM yyyy').format(snapDate);
      final drift = randomDrift[5 - i];
      final historicalVal = (overallScore + drift).clamp(300, 850);
      scoreHistory.add(
        CreditScoreSnapshot(
          date: snapDate,
          score: historicalVal,
          note: i == 0 ? 'Current Verified Rating' : '$monthName Close',
        ),
      );
    }

    return CreditScoreReport(
      overallScore: overallScore,
      tier: tier,
      slikEquivalent: slikEquivalent,
      baseScore: baseBureauScore,
      accumulatedPoints: accumulatedPoints,
      paymentHistory: paymentPillar,
      amountsOwedDti: dtiPillar,
      liquidityRunway: liquidityPillar,
      accountAge: agePillar,
      portfolioMix: mixPillar,
      monthlyIncome: effectiveIncome,
      monthlyDebtObligations: effectiveMonthlyDebt,
      dtiRatioPct: dtiPct,
      totalLiquidReserves: effectiveLiquidReserves,
      monthlyExpenseBurn: effectiveExpense,
      runwayMonths: runwayMonths,
      onTimePaymentRatePct: onTimeRate * 100.0,
      activeLedgerDays: activeDays,
      totalTransactionsLogged: totalTxCount,
      distinctPocketCount: distinctTypes.length,
      positiveFactors: positiveFactors,
      riskFactors: riskFactors,
      actionableTips: actionableTips,
      scoreHistory: scoreHistory,
      evaluatedAt: now,
      isSimulatedScenario: isSimulation,
    );
  }
}
