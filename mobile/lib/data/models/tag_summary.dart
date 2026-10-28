import 'package:peggy/core/utils/tag_utils.dart';
import 'package:peggy/data/models/transaction.dart';

/// Aggregated spending for a single `#tag`.
class TagSummary {
  final String tag;
  final int count;
  final double totalExpense;
  final double totalIncome;

  const TagSummary({
    required this.tag,
    required this.count,
    required this.totalExpense,
    required this.totalIncome,
  });

  double get net => totalIncome - totalExpense;

  /// Builds per-tag totals, sorted by expense (desc) then name.
  ///
  /// A transaction with several tags counts once under each of them, so tag
  /// totals can overlap. A tag that only appears in a split note is credited
  /// with that split's amount instead of the whole transaction. Voided and
  /// deleted transactions are ignored.
  static List<TagSummary> aggregate(Iterable<Transaction> transactions) {
    final counts = <String, int>{};
    final expense = <String, double>{};
    final income = <String, double>{};

    for (final tx in transactions) {
      if (tx.isDeleted || tx.isVoided ||
          tx.status.toLowerCase() == 'cancelled' || tx.status.toLowerCase() == 'deleted') {
        continue;
      }
      final isIncome = tx.type == TransactionType.income;
      final txLevel = TagUtils.extract(tx.description).toSet();
      final amounts = <String, double>{for (final t in txLevel) t: tx.amount};

      if (tx.isSplit) {
        for (final split in tx.splits!) {
          for (final t in TagUtils.extract(split.note)) {
            if (txLevel.contains(t)) continue;
            amounts[t] = (amounts[t] ?? 0) + split.amount;
          }
        }
      }

      amounts.forEach((tag, amount) {
        counts[tag] = (counts[tag] ?? 0) + 1;
        final bucket = isIncome ? income : expense;
        bucket[tag] = (bucket[tag] ?? 0) + amount;
      });
    }

    final result = counts.keys
        .map((tag) => TagSummary(
              tag: tag,
              count: counts[tag]!,
              totalExpense: expense[tag] ?? 0,
              totalIncome: income[tag] ?? 0,
            ))
        .toList();
    result.sort((a, b) {
      final byExpense = b.totalExpense.compareTo(a.totalExpense);
      return byExpense != 0 ? byExpense : a.tag.compareTo(b.tag);
    });
    return result;
  }
}
