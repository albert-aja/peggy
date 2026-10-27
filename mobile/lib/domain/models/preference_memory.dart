import 'dart:math' as math;

/// Local evidence only: scores are preference shares, not probabilities.
class PreferenceSuggestion {
  final String valueId;
  final double weightedShare;
  final double lead;
  final double effectiveEvidence;
  final bool isEligible;

  const PreferenceSuggestion({
    required this.valueId,
    required this.weightedShare,
    required this.lead,
    required this.effectiveEvidence,
    required this.isEligible,
  });
}

/// Implementations must scope storage to one profile and never save financial data.
abstract interface class PreferenceMemory {
  Future<PreferenceSuggestion?> suggest(
    String scopeKey, {
    Set<String>? eligibleValues,
  });
  Future<void> recordFeedback({
    required String scopeKey,
    required String valueId,
  });
  Future<void> forget(String scopeKey);
  Future<void> reset();
}

class PreferenceScorer {
  static const minimumEvidence = 3.0;
  static const minimumShare = 0.70;
  static const minimumLead = 0.20;
  static const halfLife = Duration(days: 90);

  static double decayedWeight(double weight, DateTime updatedAt, DateTime now) {
    final age = math.max(0, now.difference(updatedAt).inMilliseconds);
    return weight * math.pow(0.5, age / halfLife.inMilliseconds);
  }

  static PreferenceSuggestion? score({
    required Map<String, double> weights,
    required Map<String, int> lastUsed,
    Set<String>? eligibleValues,
  }) {
    if (weights.isEmpty) return null;
    if (weights.entries.any(
      (entry) =>
          !entry.value.isFinite ||
          entry.value < 0 ||
          !lastUsed.containsKey(entry.key),
    )) {
      throw ArgumentError('Preference weights and recency must be valid');
    }
    final total = weights.values.fold(0.0, (sum, value) => sum + value);
    if (!total.isFinite || total <= 0) return null;
    final ranked = weights.keys.toList()
      ..sort((left, right) {
        final byWeight = weights[right]!.compareTo(weights[left]!);
        if (byWeight != 0) return byWeight;
        final byRecency = lastUsed[right]!.compareTo(lastUsed[left]!);
        return byRecency != 0 ? byRecency : left.compareTo(right);
      });
    final winner = ranked.first;
    final share = weights[winner]! / total;
    final runnerUp = ranked.length > 1 ? weights[ranked[1]]! / total : 0.0;
    final lead = share - runnerUp;
    return PreferenceSuggestion(
      valueId: winner,
      weightedShare: share,
      lead: lead,
      effectiveEvidence: total,
      isEligible:
          total >= minimumEvidence - 1e-9 &&
          share >= minimumShare - 1e-9 &&
          lead >= minimumLead - 1e-9 &&
          (eligibleValues == null || eligibleValues.contains(winner)),
    );
  }
}
