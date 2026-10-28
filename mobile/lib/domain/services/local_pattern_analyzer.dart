import 'dart:math' as math;
import 'package:peggy/data/models/recurring_transaction.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/entry_preference_memory.dart';

class PatternObservation {
  final Transaction transaction;
  final String currency;
  final bool isShared;
  const PatternObservation(
    this.transaction,
    this.currency, {
    this.isShared = false,
  });
}

class RecurringCandidate {
  final Transaction source;
  final String currency;
  final RecurringFrequency frequency;
  final DateTime nextDate;
  final int observations;
  const RecurringCandidate({
    required this.source,
    required this.currency,
    required this.frequency,
    required this.nextDate,
    required this.observations,
  });
}

class LocalPatternInsight {
  final String title;
  final String explanation;
  final String currency;
  const LocalPatternInsight(this.title, this.explanation, this.currency);
}

/// Read-only heuristics. Never authorizes a payment, allocation, or schedule.
class LocalPatternAnalyzer {
  static List<PatternObservation> eligible(
    Iterable<PatternObservation> observations,
    DateTime now,
  ) {
    final byId = <String, PatternObservation>{};
    for (final item in observations) {
      final tx = item.transaction;
      final previous = byId[tx.id];
      if (previous == null ||
          tx.updatedAt.isAfter(previous.transaction.updatedAt)) {
        byId[tx.id] = item;
      }
    }
    final active = <PatternObservation>[];
    for (final item in byId.values) {
      final tx = item.transaction;
      if (tx.status != 'completed' ||
          tx.isDeleted ||
          tx.isSplit ||
          !tx.amount.isFinite ||
          tx.amount <= 0 ||
          tx.date.isAfter(now) ||
          item.currency.isEmpty ||
          now.difference(tx.date).inDays > 366) {
        continue;
      }
      active.add(item);
    }
    return active
      ..sort((a, b) => a.transaction.date.compareTo(b.transaction.date));
  }

  static DateTime _day(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static double _median(List<double> values) {
    final sorted = [...values]..sort();
    final mid = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[mid]
        : (sorted[mid - 1] + sorted[mid]) / 2;
  }

  static List<RecurringCandidate> recurring(
    Iterable<PatternObservation> observations, {
    required DateTime now,
    List<RecurringTransaction> existingRules = const [],
  }) {
    final groups =
        <
          (String, String, String, int?, String, double),
          List<PatternObservation>
        >{};
    for (final item in eligible(observations, now)) {
      final tx = item.transaction;
      final merchant = EntryPreferenceMemory.merchantKey(tx.title);
      if (merchant.isEmpty || tx.pocketId == null || item.isShared) continue;
      groups
          .putIfAbsent((
            merchant,
            tx.type.name,
            item.currency,
            tx.pocketId,
            tx.category,
            tx.amount,
          ), () => [])
          .add(item);
    }
    final result = <RecurringCandidate>[];
    for (final entries in groups.values) {
      if (entries.length < 4) continue;
      final latest = entries.last.transaction;
      if (now.difference(latest.date).inDays > 45) continue;
      final dates =
          entries.map((e) => _day(e.transaction.date)).toSet().toList()..sort();
      // Multiple entries on one day are ambiguous, not recurring evidence.
      if (dates.length != entries.length) continue;
      final recent = dates.length > 6 ? dates.sublist(dates.length - 6) : dates;
      final gaps = [
        for (var i = 1; i < recent.length; i++)
          recent[i].difference(recent[i - 1]).inHours / 24,
      ];
      RecurringFrequency? frequency;
      if (gaps.every((gap) => gap >= 0.9 && gap <= 1.1)) {
        frequency = RecurringFrequency.daily;
      } else if (gaps.every((gap) => gap >= 6 && gap <= 8)) {
        frequency = RecurringFrequency.weekly;
      } else {
        final monthly = List.generate(recent.length - 1, (i) {
          final left = recent[i];
          final right = recent[i + 1];
          final monthGap =
              (right.year - left.year) * 12 + right.month - left.month;
          final leftLast = DateTime(left.year, left.month + 1, 0).day;
          final rightLast = DateTime(right.year, right.month + 1, 0).day;
          return monthGap == 1 &&
              ((left.day - right.day).abs() <= 2 ||
                  (left.day == leftLast && right.day == rightLast));
        });
        if (monthly.every((match) => match)) {
          frequency = RecurringFrequency.monthly;
        }
      }
      if (frequency == null) continue;
      if (existingRules.any(
        (rule) =>
            EntryPreferenceMemory.merchantKey(rule.title) ==
                EntryPreferenceMemory.merchantKey(latest.title) &&
            rule.type == latest.type.name &&
            rule.amount == latest.amount &&
            (rule.currency == null || rule.currency == entries.last.currency) &&
            (rule.pocketId == null || rule.pocketId == latest.pocketId) &&
            rule.frequency == frequency,
      )) {
        continue;
      }
      final anchor = dates.last;
      var step = 1;
      DateTime next;
      do {
        if (frequency == RecurringFrequency.monthly) {
          final month = DateTime(anchor.year, anchor.month + step);
          final last = DateTime(month.year, month.month + 1, 0).day;
          final endOfMonth =
              anchor.day == DateTime(anchor.year, anchor.month + 1, 0).day;
          next = DateTime(
            month.year,
            month.month,
            endOfMonth ? last : math.min(anchor.day, last),
          );
        } else {
          next = DateTime(
            anchor.year,
            anchor.month,
            anchor.day + step * (frequency == RecurringFrequency.daily ? 1 : 7),
          );
        }
        step++;
      } while (!next.isAfter(_day(now)));
      result.add(
        RecurringCandidate(
          source: latest,
          currency: entries.last.currency,
          frequency: frequency,
          nextDate: next,
          observations: recent.length,
        ),
      );
    }
    result.sort((a, b) => a.nextDate.compareTo(b.nextDate));
    return result.take(10).toList();
  }

  static List<LocalPatternInsight> anomalies(
    Iterable<PatternObservation> observations, {
    required DateTime now,
  }) {
    final history = eligible(observations, now);
    final result = <LocalPatternInsight>[];
    for (final item in history.reversed) {
      final tx = item.transaction;
      if (tx.type != TransactionType.expense ||
          now.difference(tx.date).inDays > 30) {
        continue;
      }
      final previous = history
          .where(
            (other) =>
                other.currency == item.currency &&
                other.transaction.type == tx.type &&
                other.transaction.date.isBefore(tx.date) &&
                tx.date.difference(other.transaction.date).inDays <= 180 &&
                EntryPreferenceMemory.merchantKey(other.transaction.title) ==
                    EntryPreferenceMemory.merchantKey(tx.title),
          )
          .toList();
      if (previous.length < 8) continue;
      final values = previous.map((e) => e.transaction.amount).toList();
      final median = _median(values);
      final mad = _median(values.map((n) => (n - median).abs()).toList());
      final threshold = math.max(median * 3, median + 3 * mad);
      if (tx.amount <= threshold) continue;
      result.add(
        LocalPatternInsight(
          'Unusual amount at ${tx.title}',
          '${item.currency} ${tx.amount.toStringAsFixed(2)} versus median '
              '${median.toStringAsFixed(2)} from ${values.length} earlier entries '
              'at this merchant (180-day window). Above the larger of 3× median '
              'and median + 3× median absolute deviation. Review for context; '
              'this is not evidence of fraud.',
          item.currency,
        ),
      );
      if (result.length == 5) break;
    }
    return result;
  }

  static List<LocalPatternInsight> spendingInsights(
    Iterable<PatternObservation> observations, {
    required DateTime now,
  }) {
    final rows = eligible(
      observations,
      now,
    ).where((e) => e.transaction.type == TransactionType.expense);
    final currentStart = DateTime(now.year, now.month);
    final previousStart = DateTime(now.year, now.month - 1);
    final previousLast = DateTime(now.year, now.month, 0).day;
    final elapsedDays = math.min(now.day, previousLast);
    // Compare completed calendar days, never a partial day against a full day.
    final currentEnd = DateTime(now.year, now.month, elapsedDays);
    final previousEnd = DateTime(
      previousStart.year,
      previousStart.month,
      elapsedDays,
    );
    final groups = <(String, String), List<PatternObservation>>{};
    for (final item in rows) {
      groups
          .putIfAbsent((item.currency, item.transaction.category), () => [])
          .add(item);
    }
    final result = <LocalPatternInsight>[];
    for (final group in groups.entries) {
      final current = group.value
          .where(
            (e) =>
                !e.transaction.date.isBefore(currentStart) &&
                e.transaction.date.isBefore(currentEnd),
          )
          .toList();
      final previous = group.value
          .where(
            (e) =>
                !e.transaction.date.isBefore(previousStart) &&
                e.transaction.date.isBefore(previousEnd),
          )
          .toList();
      if (current.length < 5 || previous.length < 5) continue;
      final currentTotal = current.fold(
        0.0,
        (sum, e) => sum + e.transaction.amount,
      );
      final previousTotal = previous.fold(
        0.0,
        (sum, e) => sum + e.transaction.amount,
      );
      if (previousTotal <= 0) continue;
      final change = (currentTotal / previousTotal - 1) * 100;
      result.add(
        LocalPatternInsight(
          '${group.key.$2}: ${change >= 0 ? '+' : ''}${change.toStringAsFixed(0)}%',
          '${group.key.$1} ${currentTotal.toStringAsFixed(2)} across '
              '${current.length} entries versus ${previousTotal.toStringAsFixed(2)} '
              'across ${previous.length} last month. Same category and currency; '
              'compares the first ${elapsedDays - 1} completed days of each month. '
              'Based on available local records, not financial advice.',
          group.key.$1,
        ),
      );
    }
    result.sort((a, b) => a.title.compareTo(b.title));
    return result.take(10).toList();
  }
}
