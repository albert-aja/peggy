import 'dart:math';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/aquascape/models/financial_echo_model.dart';
import 'package:peggy/domain/services/transaction_service.dart';

class FinancialVisualMapper {
  /// Evaluates transactions safely and returns smoothed environmental state
  static FinancialEchoState computeVisualState({List<Transaction>? overrideTransactions}) {
    List<Transaction> transactions = [];
    if (overrideTransactions != null) {
      transactions = overrideTransactions;
    } else {
      try {
        transactions = TransactionService().getAllTransactions();
      } catch (_) {
        transactions = [];
      }
    }

    if (transactions.isEmpty) {
      return FinancialEchoState.neutral();
    }

    final now = DateTime.now();
    final thirtyDaysAgo = now.subtract(const Duration(days: 30));

    final recentTx = transactions
        .where((t) => t.date.isAfter(thirtyDaysAgo))
        .toList();

    if (recentTx.length < 2) {
      return FinancialEchoState.neutral();
    }

    double totalIncome = 0;
    double totalExpense = 0;
    final List<double> expenseAmounts = [];

    for (final t in recentTx) {
      if (t.type == TransactionType.income) {
        totalIncome += t.amount;
      } else {
        totalExpense += t.amount;
        expenseAmounts.add(t.amount);
      }
    }

    // 1. Flow State (Surface)
    FlowVisualState flowState = FlowVisualState.neutral;
    double flowScore = 0.75;
    String flowExplanation =
        'Surface currents flow smoothly, reflecting a balanced equilibrium between inflows and outflows.';

    if (totalIncome > 0 && totalExpense > 0) {
      final ratio = totalIncome / (totalIncome + totalExpense);
      flowScore = ratio.clamp(0.2, 1.0);
      if (ratio >= 0.5) {
        flowState = FlowVisualState.sustainable;
        flowExplanation =
            'Healthy surface currents flow smoothly. Inflows sustainably support your current expenses.';
      } else if (ratio >= 0.38) {
        flowState = FlowVisualState.activeFlow;
        flowExplanation =
            'Energetic currents. Outflows are slightly elevated relative to recent inflows.';
      } else {
        flowState = FlowVisualState.disturbed;
        flowExplanation =
            'Slightly disturbed currents. Peggy noticed outflows exceeding inflows this month.';
      }
    }

    // 2. Structure State (Coral Reef)
    StructureVisualState structureState = StructureVisualState.vibrant;
    double structureScore = 0.85;
    String structureExplanation =
        'Your coral reef is lush and colorful, indicating consistent budgeting and balance allocation.';

    if (totalExpense > 0 && totalIncome > 0) {
      final netSavings = totalIncome - totalExpense;
      if (netSavings >= 0) {
        structureState = StructureVisualState.vibrant;
        structureScore = 0.90;
        structureExplanation =
            'Corals are vibrant with rich color. Net savings reinforce your financial foundation.';
      } else if (netSavings > -totalIncome * 0.25) {
        structureState = StructureVisualState.growing;
        structureScore = 0.70;
        structureExplanation =
            'Corals are gently regrowing. Moderate spending with room to stabilize balances.';
      } else {
        structureState = StructureVisualState.subdued;
        structureScore = 0.55;
        structureExplanation =
            'Subdued coral tones. Balances contracted slightly this period; steady tracking will restore vibrancy.';
      }
    }

    // 3. Pattern State (Twilight)
    PatternVisualState patternState = PatternVisualState.serene;
    double patternScore = 0.80;
    String patternExplanation =
        'Twilight organisms drift peacefully. Your transaction cadence is steady without anomalous spikes.';

    if (expenseAmounts.length >= 3) {
      final mean = totalExpense / expenseAmounts.length;
      double varianceSum = 0;
      for (final amt in expenseAmounts) {
        varianceSum += pow(amt - mean, 2);
      }
      final stdDev = sqrt(varianceSum / expenseAmounts.length);
      final coeffVar = mean > 0 ? (stdDev / mean) : 0.0;

      if (coeffVar < 0.6) {
        patternState = PatternVisualState.serene;
        patternScore = 0.88;
        patternExplanation =
            'Serene twilight waters. Your spending amounts follow a remarkably predictable, stable pattern.';
      } else if (coeffVar < 1.2) {
        patternState = PatternVisualState.shifting;
        patternScore = 0.72;
        patternExplanation =
            'Gentle shifting twilight light. Moderate variance in transaction sizes compared to your baseline.';
      } else {
        patternState = PatternVisualState.unsettled;
        patternScore = 0.58;
        patternExplanation =
            'Visible light pulses in the twilight. A few large or unexpected outflows occurred recently.';
      }
    }

    // 4. Resilience State (Deep Ocean)
    ResilienceVisualState resilienceState = ResilienceVisualState.luminous;
    double resilienceScore = 0.82;
    String resilienceExplanation =
        'Abyssal luminescence is steady and bright. You maintain comfortable breathing room for future plans.';

    if (totalExpense > 0) {
      // Estimated buffer ratio based on positive flow margin
      final margin = (totalIncome - totalExpense) / totalExpense;
      if (margin >= 0.2) {
        resilienceState = ResilienceVisualState.luminous;
        resilienceScore = 0.92;
        resilienceExplanation =
            'Deep abyss glows with vibrant bioluminescence. Strong emergency cushion and financial resilience.';
      } else if (margin >= -0.1) {
        resilienceState = ResilienceVisualState.steady;
        resilienceScore = 0.75;
        resilienceExplanation =
            'Steady ambient glow in deep waters. Balanced reserves with stable recovery capacity.';
      } else {
        resilienceState = ResilienceVisualState.subdued;
        resilienceScore = 0.55;
        resilienceExplanation =
            'Gentle subdued illumination in the deep. Reserves are currently tight, but every recorded transaction guides recovery.';
      }
    }

    final headline = flowState == FlowVisualState.sustainable &&
            structureState == StructureVisualState.vibrant
        ? 'Ecosystem Thriving in Full Harmony'
        : 'Sanctuary in Balanced Flow';

    final summary =
        'Your marine environment reflects ${recentTx.length} recorded transactions across your pockets with calm, non-judgmental feedback.';

    return FinancialEchoState(
      flowState: flowState,
      structureState: structureState,
      patternState: patternState,
      resilienceState: resilienceState,
      flowScore: flowScore,
      structureScore: structureScore,
      patternScore: patternScore,
      resilienceScore: resilienceScore,
      flowExplanation: flowExplanation,
      structureExplanation: structureExplanation,
      patternExplanation: patternExplanation,
      resilienceExplanation: resilienceExplanation,
      ecosystemHeadline: headline,
      ecosystemSummary: summary,
    );
  }
}
