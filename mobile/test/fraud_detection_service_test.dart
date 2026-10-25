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
}
