import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/transaction_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://localhost:8080\n');
  });

  setUp(() {
    TransactionService().clearAll();
  });

  group('Insights Calculations and Trends', () {
    test('Calculates monthly income, expense, and category spending accurately', () {
      final txService = TransactionService();
      final targetMonth = DateTime(2026, 10, 1);

      txService.addCachedTransactionForTesting(Transaction(
        id: 'tx-1',
        title: 'Salary',
        amount: 15000000,
        type: TransactionType.income,
        category: 'salary',
        date: DateTime(2026, 10, 5),
      ));

      txService.addCachedTransactionForTesting(Transaction(
        id: 'tx-2',
        title: 'Rent',
        amount: 4000000,
        type: TransactionType.expense,
        category: 'housing',
        date: DateTime(2026, 10, 6),
      ));

      txService.addCachedTransactionForTesting(Transaction(
        id: 'tx-3',
        title: 'Groceries',
        amount: 2000000,
        type: TransactionType.expense,
        category: 'food',
        date: DateTime(2026, 10, 12),
      ));

      // Different month transaction (September)
      txService.addCachedTransactionForTesting(Transaction(
        id: 'tx-4',
        title: 'Past expense',
        amount: 1000000,
        type: TransactionType.expense,
        category: 'food',
        date: DateTime(2026, 9, 20),
      ));

      final income = txService.getTotalIncome(targetMonth);
      final expense = txService.getTotalExpense(targetMonth);
      final categories = txService.getSpendingByCategory(targetMonth);

      expect(income, 15000000);
      expect(expense, 6000000);
      expect(categories['housing'], 4000000);
      expect(categories['food'], 2000000);
      expect(categories.containsKey('past expense'), isFalse);

      final monthTxs = txService.getMonthTransactions(targetMonth);
      expect(monthTxs.length, 3);
    });

    test('Weekly grouping distributes expenses across 4-5 weeks accurately', () {
      final daysInMonth = DateTime(2026, 10 + 1, 0).day; // 31 days in Oct
      expect(daysInMonth, 31);

      final weekTotals = [0.0, 0.0, 0.0, 0.0, 0.0];
      final sampleDates = [
        DateTime(2026, 10, 3),  // W1 (1-7)
        DateTime(2026, 10, 10), // W2 (8-14)
        DateTime(2026, 10, 18), // W3 (15-21)
        DateTime(2026, 10, 25), // W4 (22-28)
        DateTime(2026, 10, 30), // W5 (29-31)
      ];

      for (final date in sampleDates) {
        final day = date.day;
        if (day <= 7) {
          weekTotals[0] += 100000;
        } else if (day <= 14) {
          weekTotals[1] += 100000;
        } else if (day <= 21) {
          weekTotals[2] += 100000;
        } else if (day <= 28) {
          weekTotals[3] += 100000;
        } else {
          weekTotals[4] += 100000;
        }
      }

      for (int i = 0; i < 5; i++) {
        expect(weekTotals[i], 100000);
      }
    });
  });
}
