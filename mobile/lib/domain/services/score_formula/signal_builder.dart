import 'package:peggy/domain/services/score_formula/insight_signal.dart';

double clamp01(double value) {
  return value.clamp(0.0, 1.0);
}

double normalizeRatio(double numerator, double denominator) {
  if (denominator == 0) return 0;
  return clamp01(numerator / denominator);
}

double normalizeCount(int count, int maxExpected) {
  return clamp01(count / maxExpected);
}

double calculateRecency(DateTime lastDate) {
  final days = DateTime.now().difference(lastDate).inDays;
  return 1 / (1 + days);
}

double calculateTrend(double current, double previous) {
  if (previous == 0) return 0.5;

  final change = (current - previous) / previous;

  if (change >= 0.5) return 1.0; // strong increase
  if (change >= 0.1) return 0.75; // mild increase
  if (change > -0.1) return 0.5; // stable
  if (change > -0.5) return 0.25; // decreasing
  return 0.0; // strong decrease
}

double calculateConfidence(int transactionCount) {
  const threshold = 30;
  return clamp01(transactionCount / threshold);
}

// InsightSignal buildSignal(String type, Map<String, dynamic> data) {
//   switch (type) {
//     case "food_spending":
//       return buildFoodSpendingSignal(...);
//     case "budget":
//       return buildBudgetSignal(...);
//     default:
//       throw Exception("Unknown signal type");
//   }
// }

InsightSignal buildBudgetSignal({
  required double spent,
  required double budget,
  required int transactionCount,
  required DateTime lastTransactionDate,
}) {
  final value = normalizeRatio(spent, budget);

  final confidence = calculateConfidence(transactionCount);

  final frequency = normalizeCount(transactionCount, 30);

  final trend = 0.5; // optional if not comparing periods

  final recency = calculateRecency(lastTransactionDate);

  final behaviorMultiplier = value > 1 ? 1.3 : 1.0;

  final penalty = transactionCount < 3 ? 0.6 : 1.0;

  return InsightSignal(
    type: "budget",
    value: value,
    confidence: confidence,
    frequency: frequency,
    trend: trend,
    recency: recency,
    behaviorMultiplier: behaviorMultiplier,
    penalty: penalty,
    metadata: {
      "spent": spent,
      "budget": budget,
    },
  );
}

InsightSignal buildFoodSpendingSignal({
  required double currentSpending,
  required double previousSpending,
  required double budget,
  required int transactionCount,
  required DateTime lastTransactionDate,
}) {
  final value = normalizeRatio(currentSpending, budget);

  final confidence = calculateConfidence(transactionCount);

  final frequency = normalizeCount(transactionCount, 30);

  final trend = calculateTrend(currentSpending, previousSpending);

  final recency = calculateRecency(lastTransactionDate);

  final behaviorMultiplier = transactionCount > 10 ? 1.2 : 0.9;

  final categoryMultiplier = 0.9; // food = essential

  final penalty = transactionCount < 5 ? 0.7 : 1.0;

  return InsightSignal(
    type: "food_spending",
    category: "food",
    value: value,
    confidence: confidence,
    frequency: frequency,
    trend: trend,
    recency: recency,
    behaviorMultiplier: behaviorMultiplier,
    categoryMultiplier: categoryMultiplier,
    penalty: penalty,
    metadata: {
      "currentSpending": currentSpending,
      "previousSpending": previousSpending,
      "transactionCount": transactionCount,
    },
  );
}
