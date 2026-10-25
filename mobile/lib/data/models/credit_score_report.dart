import 'package:flutter/material.dart';

/// Rating tiers reflecting global bureau metrics (FICO 300-850)
/// cross-referenced with Bank Indonesia / OJK SLIK Kolektibilitas.
enum CreditRatingTier {
  exceptional, // 800 - 850 (Prime+)
  veryGood,    // 740 - 799 (Prime)
  good,        // 670 - 739 (Near Prime)
  fair,        // 580 - 669 (Subprime)
  poor,        // 300 - 579 (Deep Subprime)
}

extension CreditRatingTierX on CreditRatingTier {
  String get label {
    switch (this) {
      case CreditRatingTier.exceptional:
        return 'Exceptional';
      case CreditRatingTier.veryGood:
        return 'Very Good';
      case CreditRatingTier.good:
        return 'Good';
      case CreditRatingTier.fair:
        return 'Fair';
      case CreditRatingTier.poor:
        return 'Poor';
    }
  }

  String get subLabel {
    switch (this) {
      case CreditRatingTier.exceptional:
        return 'Prime+ Tier';
      case CreditRatingTier.veryGood:
        return 'Prime Tier';
      case CreditRatingTier.good:
        return 'Near Prime';
      case CreditRatingTier.fair:
        return 'Subprime';
      case CreditRatingTier.poor:
        return 'Deep Subprime';
    }
  }

  Color get color {
    switch (this) {
      case CreditRatingTier.exceptional:
        return const Color(0xFF10B981); // Emerald Green
      case CreditRatingTier.veryGood:
        return const Color(0xFF059669); // Rich Green
      case CreditRatingTier.good:
        return const Color(0xFF0D9488); // Teal
      case CreditRatingTier.fair:
        return const Color(0xFFF59E0B); // Amber
      case CreditRatingTier.poor:
        return const Color(0xFFEF4444); // Crimson Red
    }
  }

  /// Indonesian OJK / Bank Indonesia SLIK Kolektibilitas equivalent.
  String get slikKolektibilitas {
    switch (this) {
      case CreditRatingTier.exceptional:
        return 'Kol 1 - Sangat Lancar';
      case CreditRatingTier.veryGood:
        return 'Kol 1 - Lancar';
      case CreditRatingTier.good:
        return 'Kol 1 - Wajar';
      case CreditRatingTier.fair:
        return 'Kol 2 - Dalam Perhatian Khusus (DPK)';
      case CreditRatingTier.poor:
        return 'Kol 3-5 - Kurang Lancar / Diragukan / Macet';
    }
  }

  String get approvalEstimate {
    switch (this) {
      case CreditRatingTier.exceptional:
        return 'Instant approval with prime rate benefits';
      case CreditRatingTier.veryGood:
        return 'High approval odds with competitive rates';
      case CreditRatingTier.good:
        return 'Standard approval odds across most institutions';
      case CreditRatingTier.fair:
        return 'Requires manual review or security deposit';
      case CreditRatingTier.poor:
        return 'High risk of rejection; rebuilding required';
    }
  }

  String get interestDiscount {
    switch (this) {
      case CreditRatingTier.exceptional:
        return '-1.50% APR Prime Discount';
      case CreditRatingTier.veryGood:
        return '-0.75% APR Preferred Rate';
      case CreditRatingTier.good:
        return 'Standard Base Lending Rate';
      case CreditRatingTier.fair:
        return '+2.00% APR Risk Surcharge';
      case CreditRatingTier.poor:
        return '+5.00% APR Subprime Rate';
    }
  }

  static CreditRatingTier fromScore(int score) {
    if (score >= 800) return CreditRatingTier.exceptional;
    if (score >= 740) return CreditRatingTier.veryGood;
    if (score >= 670) return CreditRatingTier.good;
    if (score >= 580) return CreditRatingTier.fair;
    return CreditRatingTier.poor;
  }
}

/// Individual pillar evaluation within the 300-850 scoring algorithm.
class CreditPillarScore {
  final String id;
  final String title;
  final double weightPct;     // e.g. 0.35 (35%)
  final double maxPoints;     // e.g. 192.5
  final double earnedPoints;  // points accumulated
  final double normalizedScore; // 0.0 -> 1.0 (or 0 -> 100)
  final String status;        // "Flawless", "Healthy", "Warning", etc.
  final String metricSummary; // e.g. "98.2% on-time settlement"
  final String detail;        // Explanation of how the score was derived

  const CreditPillarScore({
    required this.id,
    required this.title,
    required this.weightPct,
    required this.maxPoints,
    required this.earnedPoints,
    required this.normalizedScore,
    required this.status,
    required this.metricSummary,
    required this.detail,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'weightPct': weightPct,
    'maxPoints': maxPoints,
    'earnedPoints': earnedPoints,
    'normalizedScore': normalizedScore,
    'status': status,
    'metricSummary': metricSummary,
    'detail': detail,
  };

  factory CreditPillarScore.fromJson(Map<String, dynamic> json) => CreditPillarScore(
    id: json['id'] as String,
    title: json['title'] as String,
    weightPct: (json['weightPct'] as num).toDouble(),
    maxPoints: (json['maxPoints'] as num).toDouble(),
    earnedPoints: (json['earnedPoints'] as num).toDouble(),
    normalizedScore: (json['normalizedScore'] as num).toDouble(),
    status: json['status'] as String,
    metricSummary: json['metricSummary'] as String,
    detail: json['detail'] as String,
  );
}

/// Actionable advice with simulated point impact.
class CreditTip {
  final String id;
  final String title;
  final String description;
  final int projectedPointGain;
  final bool isHighPriority;
  final String actionLabel;

  const CreditTip({
    required this.id,
    required this.title,
    required this.description,
    required this.projectedPointGain,
    this.isHighPriority = false,
    required this.actionLabel,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'projectedPointGain': projectedPointGain,
    'isHighPriority': isHighPriority,
    'actionLabel': actionLabel,
  };

  factory CreditTip.fromJson(Map<String, dynamic> json) => CreditTip(
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String,
    projectedPointGain: json['projectedPointGain'] as int,
    isHighPriority: json['isHighPriority'] as bool? ?? false,
    actionLabel: json['actionLabel'] as String,
  );
}

/// Historical bureau rating progression point.
class CreditScoreSnapshot {
  final DateTime date;
  final int score;
  final String note;

  const CreditScoreSnapshot({
    required this.date,
    required this.score,
    required this.note,
  });

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'score': score,
    'note': note,
  };

  factory CreditScoreSnapshot.fromJson(Map<String, dynamic> json) => CreditScoreSnapshot(
    date: DateTime.parse(json['date'] as String),
    score: json['score'] as int,
    note: json['note'] as String,
  );
}

/// Comprehensive simulated credit score report modeled on FICO / SLIK.
class CreditScoreReport {
  final int overallScore; // 300 - 850
  final CreditRatingTier tier;
  final String slikEquivalent;
  final double baseScore; // 300.0
  final double accumulatedPoints; // 0.0 -> 550.0

  // The 5 Bureau Foundation Pillars
  final CreditPillarScore paymentHistory; // 35% weight (~192.5 pts)
  final CreditPillarScore amountsOwedDti; // 30% weight (~165.0 pts)
  final CreditPillarScore liquidityRunway; // 15% weight (~82.5 pts)
  final CreditPillarScore accountAge;     // 15% weight (~82.5 pts)
  final CreditPillarScore portfolioMix;   // 5% weight (~27.5 pts)

  // Underlying Core Indicators
  final double monthlyIncome;
  final double monthlyDebtObligations;
  final double dtiRatioPct;
  final double totalLiquidReserves;
  final double monthlyExpenseBurn;
  final double runwayMonths;
  final double onTimePaymentRatePct;
  final int activeLedgerDays;
  final int totalTransactionsLogged;
  final int distinctPocketCount;

  // Analysis & Guidance
  final List<String> positiveFactors;
  final List<String> riskFactors;
  final List<CreditTip> actionableTips;
  final List<CreditScoreSnapshot> scoreHistory;
  final DateTime evaluatedAt;
  final bool isSimulatedScenario;

  const CreditScoreReport({
    required this.overallScore,
    required this.tier,
    required this.slikEquivalent,
    required this.baseScore,
    required this.accumulatedPoints,
    required this.paymentHistory,
    required this.amountsOwedDti,
    required this.liquidityRunway,
    required this.accountAge,
    required this.portfolioMix,
    required this.monthlyIncome,
    required this.monthlyDebtObligations,
    required this.dtiRatioPct,
    required this.totalLiquidReserves,
    required this.monthlyExpenseBurn,
    required this.runwayMonths,
    required this.onTimePaymentRatePct,
    required this.activeLedgerDays,
    required this.totalTransactionsLogged,
    required this.distinctPocketCount,
    required this.positiveFactors,
    required this.riskFactors,
    required this.actionableTips,
    required this.scoreHistory,
    required this.evaluatedAt,
    this.isSimulatedScenario = false,
  });

  List<CreditPillarScore> get allPillars => [
    paymentHistory,
    amountsOwedDti,
    liquidityRunway,
    accountAge,
    portfolioMix,
  ];

  int get scoreDiffFromLastMonth {
    if (scoreHistory.length < 2) return 0;
    final last = scoreHistory[scoreHistory.length - 1].score;
    final prev = scoreHistory[scoreHistory.length - 2].score;
    return last - prev;
  }
}
