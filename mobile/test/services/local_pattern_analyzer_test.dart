import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/recurring_transaction.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/transaction_category_split.dart';
import 'package:peggy/domain/services/local_pattern_analyzer.dart';

void main() {
  final now = DateTime(2026, 10, 28, 12);
  PatternObservation observation(
    DateTime date, {
    String? id,
    String merchant = 'Local Laundry',
    double amount = 100,
    String currency = 'IDR',
    int? pocket = 1,
    String user = 'guest_user',
    String status = 'completed',
    bool deleted = false,
    bool split = false,
    bool shared = false,
    DateTime? updatedAt,
    TransactionType type = TransactionType.expense,
  }) => PatternObservation(
    Transaction(
      id: id ?? date.toIso8601String(),
      userId: user,
      title: merchant,
      amount: amount,
      type: type,
      category: 'household',
      date: date,
      pocketId: pocket,
      status: status,
      isDeleted: deleted,
      updatedAt: updatedAt,
      splits: split
          ? [
              TransactionCategorySplit(
                id: 's',
                transactionId: id ?? date.toIso8601String(),
                category: 'household',
                amount: amount,
              ),
            ]
          : null,
    ),
    currency,
    isShared: shared,
  );

  test('monthly end-of-month pattern preserves end-of-month next date', () {
    final rows = [
      for (final date in [
        DateTime(2026, 6, 30),
        DateTime(2026, 7, 31),
        DateTime(2026, 8, 31),
        DateTime(2026, 9, 30),
      ])
        observation(date),
    ];
    final result = LocalPatternAnalyzer.recurring(rows, now: now);
    expect(result, hasLength(1));
    expect(result.single.frequency, RecurringFrequency.monthly);
    expect(result.single.nextDate, DateTime(2026, 10, 31));
    expect(result.single.observations, 4);
  });

  test('daily and weekly intervals produce future reviewable dates', () {
    for (final gap in [1, 7]) {
      final rows = [
        for (var i = 0; i < 4; i++)
          observation(now.subtract(Duration(days: gap * i + 1))),
      ];
      final result = LocalPatternAnalyzer.recurring(rows, now: now);
      expect(result, hasLength(1));
      expect(
        result.single.frequency,
        gap == 1 ? RecurringFrequency.daily : RecurringFrequency.weekly,
      );
      expect(result.single.nextDate.isAfter(DateTime(2026, 10, 28)), isTrue);
    }
  });

  test('abstains for cold start, irregular dates, unknown currency/pocket', () {
    final regular = [
      for (var i = 0; i < 4; i++) observation(DateTime(2026, 10, 1 + i * 7)),
    ];
    expect(LocalPatternAnalyzer.recurring(regular.take(3), now: now), isEmpty);
    expect(
      LocalPatternAnalyzer.recurring([
        for (final day in [1, 5, 14, 25]) observation(DateTime(2026, 10, day)),
      ], now: now),
      isEmpty,
    );
    expect(
      LocalPatternAnalyzer.recurring([
        for (var i = 0; i < 4; i++)
          observation(DateTime(2026, 10, 1 + i * 7), currency: ''),
      ], now: now),
      isEmpty,
    );
    expect(
      LocalPatternAnalyzer.recurring([
        for (var i = 0; i < 4; i++)
          observation(DateTime(2026, 10, 1 + i * 7), pocket: null),
      ], now: now),
      isEmpty,
    );
  });

  test(
    'never combines currencies, pockets, income/expense or variable amounts',
    () {
      for (final field in ['currency', 'pocket', 'type', 'amount']) {
        final rows = [
          for (var i = 0; i < 4; i++)
            observation(
              DateTime(2026, 10, 1 + i * 7),
              currency: field == 'currency' && i.isEven ? 'USD' : 'IDR',
              pocket: field == 'pocket' && i.isEven ? 2 : 1,
              type: field == 'type' && i.isEven
                  ? TransactionType.income
                  : TransactionType.expense,
              amount: field == 'amount' ? 100.0 + i : 100,
            ),
        ];
        expect(
          LocalPatternAnalyzer.recurring(rows, now: now),
          isEmpty,
          reason: field,
        );
      }
    },
  );

  test(
    'excludes split, voided, pending, future, deleted and invalid amounts',
    () {
      expect(
        LocalPatternAnalyzer.eligible([
          observation(now, split: true),
          observation(now, status: 'voided', id: 'void'),
          observation(now, status: 'pending', id: 'pending'),
          observation(now.add(const Duration(days: 1))),
          observation(now, deleted: true, id: 'deleted'),
          observation(now, amount: double.nan, id: 'nan'),
          observation(now, amount: -1, id: 'negative'),
        ], now),
        isEmpty,
      );
    },
  );

  test('duplicate transaction ids cannot inflate recurring evidence', () {
    final rows = [
      for (var i = 0; i < 4; i++)
        observation(DateTime(2026, 10, 1 + i * 7), id: 'same'),
    ];
    expect(LocalPatternAnalyzer.recurring(rows, now: now), isEmpty);
  });

  test('shared-pocket history never proposes unattended schedules', () {
    final rows = [
      for (var i = 0; i < 4; i++)
        observation(DateTime(2026, 10, 1 + i * 7), shared: true),
    ];
    expect(LocalPatternAnalyzer.recurring(rows, now: now), isEmpty);
    expect(LocalPatternAnalyzer.eligible(rows, now), hasLength(4));
  });

  test(
    'latest deleted revision invalidates an older completed observation',
    () {
      final old = observation(now, id: 'edited', updatedAt: now);
      final deleted = observation(
        now,
        id: 'edited',
        deleted: true,
        updatedAt: now.add(const Duration(seconds: 1)),
      );
      expect(LocalPatternAnalyzer.eligible([old, deleted], now), isEmpty);
      expect(LocalPatternAnalyzer.eligible([deleted, old], now), isEmpty);
    },
  );

  test('existing schedule and stale history suppress repeated proposals', () {
    final rows = [
      for (var i = 0; i < 4; i++) observation(DateTime(2026, 10, 1 + i * 7)),
    ];
    final existing = RecurringTransaction(
      id: 'rule',
      title: 'Local Laundry',
      amount: 100,
      type: 'expense',
      category: 'household',
      frequency: RecurringFrequency.weekly,
      startDate: now,
      nextExecutionDate: now,
      isActive: false,
    );
    expect(
      LocalPatternAnalyzer.recurring(rows, now: now, existingRules: [existing]),
      isEmpty,
    );
    expect(
      LocalPatternAnalyzer.recurring(
        rows,
        now: now,
        existingRules: [existing.copyWith(currency: 'USD', pocketId: 1)],
      ),
      hasLength(1),
    );
    expect(
      LocalPatternAnalyzer.recurring(rows, now: DateTime(2027, 3, 1)),
      isEmpty,
    );
  });

  test(
    'outlier requires eight prior same-merchant/currency expense observations',
    () {
      final rows = [
        for (var i = 0; i < 8; i++) observation(DateTime(2026, 10, 1 + i)),
        observation(DateTime(2026, 10, 26), amount: 400),
      ];
      final result = LocalPatternAnalyzer.anomalies(rows, now: now);
      expect(result, hasLength(1));
      expect(result.single.explanation, contains('median 100.00'));
      expect(result.single.explanation, contains('not evidence of fraud'));
      expect(LocalPatternAnalyzer.anomalies(rows.skip(1), now: now), isEmpty);
      expect(
        LocalPatternAnalyzer.anomalies([
          ...rows.take(8),
          observation(DateTime(2026, 10, 26), amount: 400, currency: 'USD'),
        ], now: now),
        isEmpty,
      );
    },
  );

  test(
    'outlier equality abstains and future evidence never supplies baseline',
    () {
      final rows = [
        for (var i = 0; i < 8; i++) observation(DateTime(2026, 10, 1 + i)),
      ];
      expect(
        LocalPatternAnalyzer.anomalies([
          ...rows,
          observation(DateTime(2026, 10, 26), amount: 300),
        ], now: now),
        isEmpty,
      );
      expect(
        LocalPatternAnalyzer.anomalies([
          observation(DateTime(2026, 10, 1), amount: 500),
          ...rows.map(
            (row) =>
                observation(row.transaction.date.add(const Duration(days: 15))),
          ),
        ], now: now),
        isEmpty,
      );
    },
  );

  test(
    'insights compare completed equal days with per-currency sample minimum',
    () {
      final rows = [
        for (var i = 1; i <= 5; i++) ...[
          observation(DateTime(2026, 9, i), amount: 100),
          observation(DateTime(2026, 10, i), amount: 200),
        ],
        observation(DateTime(2026, 10, 28), amount: 10000),
        observation(DateTime(2026, 9, 28), amount: 10000),
      ];
      final result = LocalPatternAnalyzer.spendingInsights(rows, now: now);
      expect(result, hasLength(1));
      expect(result.single.title, contains('+100%'));
      expect(result.single.explanation, contains('27 completed days'));
      expect(
        LocalPatternAnalyzer.spendingInsights(rows.skip(2), now: now),
        isEmpty,
      );
    },
  );
}
