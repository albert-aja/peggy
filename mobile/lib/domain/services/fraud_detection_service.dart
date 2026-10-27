import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/core/network/api_client.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/app_lock_service.dart';

enum FraudRiskLevel { low, medium, high }

/// Administrator review outcome for an alert (advisory only; never changes
/// transactions or balances). Mirrors the backend `review_status` values.
enum FraudReviewStatus { pending, confirmedFraud, falsePositive, escalated }

extension FraudReviewStatusWire on FraudReviewStatus {
  String get wire {
    switch (this) {
      case FraudReviewStatus.pending:
        return 'PENDING';
      case FraudReviewStatus.confirmedFraud:
        return 'CONFIRMED_FRAUD';
      case FraudReviewStatus.falsePositive:
        return 'FALSE_POSITIVE';
      case FraudReviewStatus.escalated:
        return 'ESCALATED';
    }
  }

  static FraudReviewStatus? fromWire(Object? value) {
    switch (value) {
      case 'PENDING':
        return FraudReviewStatus.pending;
      case 'CONFIRMED_FRAUD':
        return FraudReviewStatus.confirmedFraud;
      case 'FALSE_POSITIVE':
        return FraudReviewStatus.falsePositive;
      case 'ESCALATED':
        return FraudReviewStatus.escalated;
    }
    return null;
  }
}

/// One rule's contribution to a risk score, e.g. `AMOUNT_OUTLIER +40`.
class RiskSignal {
  final String code;
  final int points;
  final String message;

  const RiskSignal(this.code, this.points, this.message);

  Map<String, dynamic> toJson() => {'code': code, 'points': points, 'message': message};

  factory RiskSignal.fromJson(Map<String, dynamic> j) => RiskSignal(
        (j['code'] ?? '') as String,
        ((j['points'] ?? 0) as num).toInt(),
        (j['message'] ?? '') as String,
      );
}

/// Outcome of scoring one transaction against the user's own behaviour.
class FraudAssessment {
  final int score;
  final FraudRiskLevel level;
  final List<String> reasons;

  /// Per-rule breakdown. Points may sum to more than [score] when the total
  /// was capped at 100.
  final List<RiskSignal> signals;

  const FraudAssessment(this.score, this.level, this.reasons,
      [this.signals = const []]);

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

  /// Per-rule score breakdown (empty for alerts stored by older app versions).
  final List<RiskSignal> signals;

  /// Whether the alert metadata has been uploaded for administrator review.
  final bool synced;

  /// Administrator verdict, if one was received. Advisory only.
  final FraudReviewStatus? reviewStatus;
  final String? reviewNote;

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
    this.signals = const [],
    this.synced = false,
    this.reviewStatus,
    this.reviewNote,
  });

  SecurityAlert copyWith({
    bool? acknowledged,
    bool? synced,
    FraudReviewStatus? reviewStatus,
    String? reviewNote,
  }) =>
      SecurityAlert(
        id: id,
        createdAt: createdAt,
        level: level,
        score: score,
        title: title,
        amount: amount,
        transactionId: transactionId,
        reasons: reasons,
        acknowledged: acknowledged ?? this.acknowledged,
        signals: signals,
        synced: synced ?? this.synced,
        reviewStatus: reviewStatus ?? this.reviewStatus,
        reviewNote: reviewNote ?? this.reviewNote,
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
        'signals': signals.map((s) => s.toJson()).toList(),
        'synced': synced,
        'reviewStatus': reviewStatus?.wire,
        'reviewNote': reviewNote,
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
        signals: ((j['signals'] as List?) ?? const [])
            .map((e) => RiskSignal.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        synced: j['synced'] == true,
        reviewStatus: FraudReviewStatusWire.fromWire(j['reviewStatus']),
        reviewNote: j['reviewNote'] as String?,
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

    final signals = <RiskSignal>[];
    void addSignal(String code, int points, String message) {
      score += points;
      reasons.add(message);
      signals.add(RiskSignal(code, points, message));
    }

    // 1. Amount outlier relative to personal spending pattern.
    if (amounts.length >= minHistoryForAmountCheck) {
      final variance =
          amounts.map((a) => math.pow(a - mean, 2)).reduce((a, b) => a + b) /
              amounts.length;
      final std = math.sqrt(variance);
      final z = std > 0 ? (tx.amount - mean) / std : 0.0;
      if (z > 3 && tx.amount > mean * 2) {
        addSignal('AMOUNT_OUTLIER', 40,
            'Amount is far above your usual spending (avg ${mean.toStringAsFixed(0)}).');
      } else if (z > 2 && tx.amount > mean * 1.5) {
        addSignal('AMOUNT_OUTLIER', 20,
            'Amount is higher than your typical spending.');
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
      addSignal('VELOCITY_BURST', 30, '$burst expenses recorded within 10 minutes.');
    } else if (burst >= 3) {
      addSignal('VELOCITY_BURST', 15, 'Several expenses recorded within 10 minutes.');
    }

    // 3. Odd hours with an above-average amount.
    if (when.hour < 5 && amounts.isNotEmpty && tx.amount > mean * 1.5) {
      addSignal('ODD_HOUR', 15, 'Large expense at an unusual hour (${when.hour}:00).');
    }

    // 4. Unfamiliar merchant paired with a large amount.
    final knownTitles = expenses.map((t) => t.title.trim().toLowerCase()).toSet();
    if (amounts.length >= minHistoryForAmountCheck &&
        !knownTitles.contains(tx.title.trim().toLowerCase()) &&
        tx.amount > mean * 2) {
      addSignal('NEW_MERCHANT', 15,
          'First time paying "${tx.title}" and the amount is large.');
    }

    score = score.clamp(0, 100);
    final level = score >= 60
        ? FraudRiskLevel.high
        : score >= 30
            ? FraudRiskLevel.medium
            : FraudRiskLevel.low;
    return FraudAssessment(score, level, reasons, signals);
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
        signals: assessment.signals,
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
      // Hand the alert to the review queue in the background; failures are
      // silent and retried on the next sync trigger.
      unawaited(syncWithServer());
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

  Dio? _dioOverride;
  void setDioForTesting(Dio? dio) => _dioOverride = dio;
  Dio get _dio => _dioOverride ?? ApiClient().dio;

  static const String _lastVerdictPollKey = 'fraud_alerts_last_verdict_poll_v1';

  /// Synchronises local security alerts with the backend Behavioral Fraud Review Center:
  /// 1. Uploads un-synced alert metadata (never raw history).
  /// 2. Polls for reviewer verdicts on previously uploaded alerts.
  /// 3. Updates local alert status and note accordingly.
  /// Non-blocking, best-effort: silently skips on offline / unauthenticated states.
  Future<void> syncWithServer() async {
    try {
      if (_dioOverride == null) {
        try {
          if (Supabase.instance.client.auth.currentSession == null) return;
        } catch (_) {
          return;
        }
      }

      final alerts = await getAlerts();
      final unSynced = alerts.where((a) => !a.synced).toList();

      if (unSynced.isNotEmpty) {
        final payload = {
          'alerts': unSynced
              .map((a) => {
                    'clientAlertId': a.id,
                    'transactionRef': a.transactionId,
                    'title': a.title,
                    'amount': a.amount,
                    'riskLevel': a.level.name.toUpperCase(),
                    'riskScore': a.score,
                    'signals': a.signals.map((s) => s.toJson()).toList(),
                    'reasons': a.reasons,
                    'detectedAt': a.createdAt.toUtc().toIso8601String(),
                  })
              .toList(),
        };

        final response = await _dio.post(
          '/api/v1/me/fraud-alerts',
          data: payload,
        );

        if (response.statusCode == 200 && response.data != null) {
          final resData = response.data['data'] as Map<String, dynamic>?;
          final handled =
              ((resData?['handledClientAlertIds'] as List?) ?? const [])
                  .cast<String>()
                  .toSet();
          if (handled.isNotEmpty) {
            await _save([
              for (final a in alerts)
                handled.contains(a.id) ? a.copyWith(synced: true) : a,
            ]);
          }
        }
      }

      // Poll for review verdicts
      final prefs = await SharedPreferences.getInstance();
      final lastPollStr = prefs.getString(_lastVerdictPollKey);
      final params = <String, dynamic>{};
      if (lastPollStr != null && lastPollStr.isNotEmpty) {
        params['since'] = lastPollStr;
      }

      final verdictRes = await _dio.get(
        '/api/v1/me/fraud-alerts/verdicts',
        queryParameters: params,
      );

      if (verdictRes.statusCode == 200 && verdictRes.data != null) {
        final records = (verdictRes.data['data'] as List?) ?? const [];
        if (records.isNotEmpty) {
          final currentAlerts = await getAlerts();
          final verdictMap = <String, Map<String, dynamic>>{};
          DateTime? maxReviewedAt;

          for (final raw in records) {
            if (raw is Map) {
              final m = Map<String, dynamic>.from(raw);
              final cId = m['clientAlertId'] as String?;
              if (cId != null) verdictMap[cId] = m;
              final rAtStr = m['reviewedAt'] as String?;
              if (rAtStr != null) {
                final rAt = DateTime.tryParse(rAtStr);
                if (rAt != null &&
                    (maxReviewedAt == null || rAt.isAfter(maxReviewedAt))) {
                  maxReviewedAt = rAt;
                }
              }
            }
          }

          if (verdictMap.isNotEmpty) {
            final updated = currentAlerts.map((a) {
              final v = verdictMap[a.id];
              if (v == null) return a;
              final status = FraudReviewStatusWire.fromWire(v['reviewStatus']);
              final note = v['reviewNote'] as String?;
              final autoAck =
                  status == FraudReviewStatus.falsePositive ? true : a.acknowledged;
              return a.copyWith(
                reviewStatus: status,
                reviewNote: note,
                acknowledged: autoAck,
              );
            }).toList();
            await _save(updated);
          }

          if (maxReviewedAt != null) {
            await prefs.setString(
              _lastVerdictPollKey,
              maxReviewedAt.toUtc().toIso8601String(),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Fraud alert sync skipped: $e');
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

