import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/core/utils/tag_utils.dart';
import 'package:peggy/data/models/tag_summary.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/transaction_category_split.dart';
import 'package:peggy/data/models/transaction_search_filter.dart';

Transaction _tx(
  String id,
  double amount, {
  String? description,
  TransactionType type = TransactionType.expense,
  String status = 'completed',
  bool isDeleted = false,
  List<TransactionCategorySplit>? splits,
}) {
  return Transaction(
    id: id,
    title: 'Tx $id',
    amount: amount,
    type: type,
    category: 'food',
    date: DateTime(2026, 6, 15),
    description: description,
    status: status,
    isDeleted: isDeleted,
    splits: splits,
  );
}

void main() {
  group('TagUtils', () {
    test('extracts unique lowercase tags in order', () {
      expect(
        TagUtils.extract('Trip #Vacation2026 with #reimbursable and #vacation2026 again'),
        ['vacation2026', 'reimbursable'],
      );
    });

    test('ignores numeric-only, mid-word and double hashes', () {
      expect(TagUtils.extract('item #1, page#anchor, ##x, a&#b'), isEmpty);
    });

    test('supports unicode letters and underscores, stops at punctuation', () {
      expect(TagUtils.extract('#tax_deductible, #café!'), ['tax_deductible', 'café']);
    });

    test('null and empty yield no tags', () {
      expect(TagUtils.extract(null), isEmpty);
      expect(TagUtils.extract(''), isEmpty);
    });

    test('append adds once and normalizes', () {
      expect(TagUtils.append('', '#Trip'), '#trip');
      expect(TagUtils.append('Lunch ', 'trip'), 'Lunch #trip');
      expect(TagUtils.append('Lunch #trip', 'TRIP'), 'Lunch #trip');
    });
  });

  group('Transaction.tags and filter', () {
    test('tags come from description and split notes', () {
      final tx = _tx(
        'a',
        100,
        description: 'Dinner #Team',
        splits: const [
          TransactionCategorySplit(id: 's1', transactionId: 'a', category: 'food', amount: 60, note: '#taxDeductible'),
          TransactionCategorySplit(id: 's2', transactionId: 'a', category: 'health', amount: 40, note: 'none'),
        ],
      );
      expect(tx.tags, ['team', 'taxdeductible']);
    });

    test('filter matches any selected tag, case-insensitively', () {
      final a = _tx('a', 10, description: '#trip');
      final b = _tx('b', 10, description: '#work');
      final c = _tx('c', 10, description: 'no tags');

      const trip = TransactionSearchFilter(tags: {'trip'});
      expect(trip.matches(a), isTrue);
      expect(trip.matches(b), isFalse);
      expect(trip.matches(c), isFalse);

      const either = TransactionSearchFilter(tags: {'TRIP', 'work'});
      expect(either.matches(a), isTrue);
      expect(either.matches(b), isTrue);
      expect(either.matches(c), isFalse);

      expect(trip.isActive, isTrue);
      expect(trip.activeFilterCount, 1);
      expect(trip.copyWith(clearTags: true).tags, isEmpty);
      expect(TransactionSearchFilter.fromJson(either.toJson()).tags, either.tags);
    });
  });

  group('TagSummary.aggregate', () {
    test('sums expense/income per tag, skips voided and deleted', () {
      final summaries = TagSummary.aggregate([
        _tx('1', 100, description: '#trip #food'),
        _tx('2', 50, description: '#trip'),
        _tx('3', 500, description: '#trip', type: TransactionType.income),
        _tx('4', 999, description: '#trip', status: 'voided'),
        _tx('5', 999, description: '#trip', isDeleted: true),
        _tx('6', 25, description: 'untagged'),
      ]);

      expect(summaries.map((s) => s.tag), ['trip', 'food']);
      final trip = summaries.first;
      expect(trip.count, 3);
      expect(trip.totalExpense, 150);
      expect(trip.totalIncome, 500);
      expect(trip.net, 350);
      expect(summaries.last.totalExpense, 100); // multi-tag tx counted under each tag
    });

    test('tag only in a split note is credited with that split amount', () {
      final summaries = TagSummary.aggregate([
        _tx(
          '1',
          100,
          description: '#groceries',
          splits: const [
            TransactionCategorySplit(id: 's1', transactionId: '1', category: 'food', amount: 70, note: 'rice'),
            TransactionCategorySplit(id: 's2', transactionId: '1', category: 'health', amount: 30, note: '#taxDeductible'),
          ],
        ),
      ]);

      final byTag = {for (final s in summaries) s.tag: s};
      expect(byTag['groceries']!.totalExpense, 100);
      expect(byTag['taxdeductible']!.totalExpense, 30);
    });
  });
}
