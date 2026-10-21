import 'package:peggy/domain/services/score_formula/insight_signal.dart';

double calculateScore(InsightSignal signal) {
  final base =
      (signal.value * 0.35) +
      (signal.confidence * 0.20) +
      (signal.frequency * 0.15) +
      (signal.trend * 0.15) +
      (signal.recency * 0.15);

  return base * signal.multiplier * signal.penalty;
}
