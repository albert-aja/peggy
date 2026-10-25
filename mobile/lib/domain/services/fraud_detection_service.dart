import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/app_lock_service.dart';

enum FraudRiskLevel { low, medium, high }

/// Outcome of scoring one transaction against the user's own behaviour.
class FraudAssessment {
  final int score;
  final FraudRiskLevel level;
  final List<String> reasons;

  const FraudAssessment(this.score, this.level, this.reasons);

  bool get isSuspicious => level != FraudRiskLevel.low;
}

/// A persisted security alert raised by the behavioural fraud detector.
class SecurityAlert {
  final String id;
  final DateTime createdAt;
  final FraudRiskLevel level;
  final int score;
  final String title;
  final double amount;
  final String transactionId;
  final List<String> reasons;
  final bool acknowledged;

  const SecurityAlert({
    required this.id,
    required this.createdAt,
    required this.level,
    required this.score,
    required this.title,
    required this.amount,
    required this.transactionId,
    required this.reasons,
    this.acknowledged = false,
  });

  SecurityAlert copyWith({bool? acknowledged}) => SecurityAlert(
        id: id,
        createdAt: createdAt,
        level: level,
        score: score,
        title: title,
        amount: amount,
        transactionId: transactionId,
        reasons: reasons,
        acknowledged: acknowledged ?? this.acknowledged,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'createdAt': createdAt.toIso8601String(),
        'level': level.name,
        'score': score,
        'title': title,
        'amount': amount,
        'transactionId': transactionId,
        'reasons': reasons,
        'acknowledged': acknowledged,
      };

  factory SecurityAlert.fromJson(Map<String, dynamic> j) => SecurityAlert(
        id: j['id'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
        level: FraudRiskLevel.values.firstWhere(
          (l) => l.name == j['level'],
          orElse: () => FraudRiskLevel.medium,
        ),
        score: (j['score'] as num).toInt(),
        title: (j['title'] ?? '') as String,
        amount: (j['amount'] as num).toDouble(),
        transactionId: (j['transactionId'] ?? '') as String,
        reasons: ((j['reasons'] as List?) ?? const []).cast<String>(),
        acknowledged: j['acknowledged'] == true,
      );
}

/// Behavioural fraud detection. Scores new expenses against the user's own
/// history (amount outliers, rapid-fire bursts, odd hours, unfamiliar
/// merchants), stores alerts locally and steps up protection (app lock) on
/// high-risk activity. Pure scoring lives in [assess] for easy testing.
class FraudDetectionService {
  static final FraudDetectionService _instance = FraudDetectionService._internal();
  factory FraudDetectionService() => _instance;
  FraudDetectionService._internal();

  static const String _prefsKey = 'security_alerts_v1';
  static const int maxStoredAlerts = 50;
  static const int minHistoryForAmountCheck = 5;

  /// Alerts count changes notifier for badges / lists.
  final ValueNotifier<int> unacknowledgedCount = ValueNotifier<int>(0);

  /// Called when an alert is high risk. Defaults to locking the app.
  VoidCallback? onHighRisk;

  /// Score [tx] against [history] (transactions that existed before [tx]).
  static FraudAssessment assess(
    Transaction tx,
    List<Transaction> history, {
    DateTime? now,
  }) {
    final reasons = <String>[];
    var score = 0;

    if (tx.isIncome || tx.isVoided || tx.isDeleted) {
      return const FraudAssessment(0, FraudRiskLevel.low, []);
    }

    final when = tx.date;
    final expenses = history
        .where((t) => t.isExpense && !t.isVoided && !t.isDeleted && t.id != tx.id)
        .toList();
    final amounts = expenses.map((t) => t.amount).toList();

    double mean = 0;
    if (amounts.isNotEmpty) {
      mean = amounts.reduce((a, b) => a + b) / amounts.length;
    }

    // 1. Amount outlier relative to personal spending pattern.
    if (amounts.length >= minHistoryForAmountCheck) {
      final variance =
          amounts.map((a) => math.pow(a - mean, 2)).reduce((a, b) => a + b) /
              amounts.length;
      final std = math.sqrt(variance);
      final z = std > 0 ? (tx.amount - mean) / std : 0.0;
      if (z > 3 && tx.amount > mean * 2) {
        score += 40;
        reasons.add('Amount is far above your usual spending '
            '(avg ${mean.toStringAsFixed(0)}).');
      } else if (z > 2 && tx.amount > mean * 1.5) {
        score += 20;
        reasons.add('Amount is higher than your typical spending.');
      }
    }

    // 2. Velocity: bursts of expenses in a short window.
    final burst = expenses
        .where((t) =>
            t.date.isBefore(when.add(const Duration(seconds: 1))) &&
            when.difference(t.date).inMinutes < 10)
        .length +
        1;
    if (burst >= 5) {
      score += 30;
      reasons.add('$burst expenses recorded within 10 minutes.');
    } else if (burst >= 3) {
      score += 15;
      reasons.add('Several expenses recorded within 10 minutes.');
    }

    // 3. Odd hours with an above-average amount.
    if (when.hour < 5 && amounts.isNotEmpty && tx.amount > mean * 1.5) {
      score += 15;
      reasons.add('Large expense at an unusual hour (${when.hour}:00).');
    }

    // 4. Unfamiliar merchant paired with a large amount.
    final knownTitles = expenses.map((t) => t.title.trim().toLowerCase()).toSet();
    if (amounts.length >= minHistoryForAmountCheck &&
        !knownTitles.contains(tx.title.trim().toLowerCase()) &&
        tx.amount > mean * 2) {
      score += 15;
      reasons.add('First time paying "${tx.title}" and the amount is large.');
    }

    score = score.clamp(0, 100);
    final level = score >= 60
        ? FraudRiskLevel.high
        : score >= 30
            ? FraudRiskLevel.medium
            : FraudRiskLevel.low;
    return FraudAssessment(score, level, reasons);
  }

  /// Screen a freshly-created transaction. Never throws.
  Future<FraudAssessment?> screen(
    Transaction tx,
    List<Transaction> historyBefore,
  ) async {
    try {
      final assessment = assess(tx, historyBefore);
      if (!assessment.isSuspicious) return assessment;

      final alert = SecurityAlert(
        id: const Uuid().v4(),
        createdAt: DateTime.now(),
        level: assessment.level,
        score: assessment.score,
        title: tx.title,
        amount: tx.amount,
        transactionId: tx.id,
        reasons: assessment.reasons,
      );
      await _append(alert);

      if (assessment.level == FraudRiskLevel.high) {
        final cb = onHighRisk;
        if (cb != null) {
          cb();
        } else if (AppLockService().isAppLockEnabled) {
          AppLockService().lockNow();
        }
      }
      return assessment;
    } catch (e) {
      debugPrint('Fraud screening skipped: $e');
      return null;
    }
  }

  Future<List<SecurityAlert>> getAlerts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) {
        unacknowledgedCount.value = 0;
        return [];
      }
      final list = (jsonDecode(raw) as List)
          .map((e) => SecurityAlert.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      unacknowledgedCount.value = list.where((a) => !a.acknowledged).length;
      return list;
    } catch (_) {
      return [];
    }
  }

  Future<void> acknowledge(String alertId) async {
    final alerts = await getAlerts();
    await _save([
      for (final a in alerts) a.id == alertId ? a.copyWith(acknowledged: true) : a,
    ]);
  }

  Future<void> acknowledgeAll() async {
    final alerts = await getAlerts();
    await _save([for (final a in alerts) a.copyWith(acknowledged: true)]);
  }

  Future<void> clear() => _save(const []);

  Future<void> _append(SecurityAlert alert) async {
    final alerts = await getAlerts();
    final next = [alert, ...alerts];
    await _save(next.take(maxStoredAlerts).toList());
  }

  Future<void> _save(List<SecurityAlert> alerts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode(alerts.map((a) => a.toJson()).toList()),
    );
    unacknowledgedCount.value = alerts.where((a) => !a.acknowledged).length;
  }
}
