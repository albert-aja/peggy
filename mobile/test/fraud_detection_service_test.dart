import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/fraud_detection_service.dart';

Transaction _tx(String id, double amount, DateTime date,
    {String title = 'Coffee', TransactionType type = TransactionType.expense}) {
  return Transaction(
    id: id,
    title: title,
    amount: amount,
    type: type,
    category: 'food',
    date: date,
  );
}

void main() {
  final base = DateTime(2026, 1, 10, 14, 0);
  final history = [
    for (var i = 0; i < 10; i++)
      _tx('h$i', 50 + (i % 3) * 5.0, base.subtract(Duration(days: i + 1))),
  ];

  test('normal expense is low risk', () {
    final a = FraudDetectionService.assess(_tx('n', 55, base), history);
    expect(a.level, FraudRiskLevel.low);
    expect(a.reasons, isEmpty);
  });

  test('huge amount at new merchant is flagged', () {
    final a = FraudDetectionService.assess(
        _tx('big', 5000, base, title: 'Unknown Store'), history);
    expect(a.isSuspicious, isTrue);
    expect(a.score, greaterThanOrEqualTo(55));
  });

  test('burst of expenses raises velocity risk', () {
    final burst = [
      for (var i = 0; i < 5; i++)
        _tx('b$i', 50, base.subtract(Duration(minutes: i + 1))),
    ];
    final a = FraudDetectionService.assess(_tx('now', 50, base), [...history, ...burst]);
    expect(a.reasons.any((r) => r.contains('within 10 minutes')), isTrue);
    expect(a.isSuspicious, isTrue);
  });

  test('income and voided transactions are never flagged', () {
    expect(
      FraudDetectionService.assess(
          _tx('i', 99999, base, type: TransactionType.income), history).level,
      FraudRiskLevel.low,
    );
  });

  test('short history skips amount outlier check', () {
    final a = FraudDetectionService.assess(_tx('x', 9999, base), history.take(2).toList());
    expect(a.level, FraudRiskLevel.low);
  });

  test('assessment records structured signals with points', () {
    final oddHourTx = Transaction(
      id: 'odd',
      title: 'Brand New Store',
      amount: 5000,
      type: TransactionType.expense,
      category: 'food',
      date: DateTime(2026, 1, 10, 3, 30), // 03:30 AM
    );
    final burst = [
      for (var i = 0; i < 5; i++)
        _tx('b$i', 50, oddHourTx.date.subtract(Duration(minutes: i + 1))),
    ];

    final a = FraudDetectionService.assess(oddHourTx, [...history, ...burst]);
    expect(a.signals, isNotEmpty);
    final codes = a.signals.map((s) => s.code).toSet();
    expect(codes.contains('AMOUNT_OUTLIER'), isTrue);
    expect(codes.contains('VELOCITY_BURST'), isTrue);
    expect(codes.contains('ODD_HOUR'), isTrue);
    expect(codes.contains('NEW_MERCHANT'), isTrue);
    expect(a.score, equals(100)); // clamped at 100
  });

  test('SecurityAlert serialization preserves signals, sync and review status', () {
    final alert = SecurityAlert(
      id: 'alert-uuid-1',
      createdAt: DateTime.utc(2026, 1, 10, 12, 0),
      level: FraudRiskLevel.high,
      score: 85,
      title: 'High Risk Tx',
      amount: 4500000,
      transactionId: 'tx-ref-123',
      reasons: const ['Amount far above average', 'Unfamiliar merchant'],
      signals: const [
        RiskSignal('AMOUNT_OUTLIER', 40, 'Amount far above average'),
        RiskSignal('NEW_MERCHANT', 15, 'Unfamiliar merchant'),
      ],
      synced: true,
      reviewStatus: FraudReviewStatus.falsePositive,
      reviewNote: 'Legitimate equipment purchase confirmed by user',
    );

    final json = alert.toJson();
    expect(json['id'], equals('alert-uuid-1'));
    expect(json['synced'], isTrue);
    expect(json['reviewStatus'], equals('FALSE_POSITIVE'));
    expect(json['reviewNote'], contains('Legitimate equipment purchase'));

    final restored = SecurityAlert.fromJson(json);
    expect(restored.id, equals(alert.id));
    expect(restored.score, equals(alert.score));
    expect(restored.level, equals(FraudRiskLevel.high));
    expect(restored.synced, isTrue);
    expect(restored.reviewStatus, equals(FraudReviewStatus.falsePositive));
    expect(restored.reviewNote, equals(alert.reviewNote));
    expect(restored.signals.length, equals(2));
    expect(restored.signals[0].code, equals('AMOUNT_OUTLIER'));
    expect(restored.signals[0].points, equals(40));
  });

  test('FraudReviewStatus wire conversions', () {
    expect(FraudReviewStatus.pending.wire, equals('PENDING'));
    expect(FraudReviewStatus.confirmedFraud.wire, equals('CONFIRMED_FRAUD'));
    expect(FraudReviewStatus.falsePositive.wire, equals('FALSE_POSITIVE'));
    expect(FraudReviewStatus.escalated.wire, equals('ESCALATED'));

    expect(FraudReviewStatusWire.fromWire('PENDING'), equals(FraudReviewStatus.pending));
    expect(FraudReviewStatusWire.fromWire('CONFIRMED_FRAUD'), equals(FraudReviewStatus.confirmedFraud));
    expect(FraudReviewStatusWire.fromWire('FALSE_POSITIVE'), equals(FraudReviewStatus.falsePositive));
    expect(FraudReviewStatusWire.fromWire('ESCALATED'), equals(FraudReviewStatus.escalated));
    expect(FraudReviewStatusWire.fromWire('UNKNOWN'), isNull);
  });
}

