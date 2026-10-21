import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/domain/entities/email_digest_model.dart';

void main() {
  group('UserEmailPreference Model Tests', () {
    test('initializes and serializes round-trip', () {
      final now = DateTime(2026, 9, 30, 8, 0);
      final pref = UserEmailPreference(
        userId: 10,
        email: 'albert@peggy.app',
        monthlyDigestEnabled: true,
        budgetAlertsEnabled: false,
        billRemindersEnabled: true,
        preferredCurrency: 'IDR',
        lastDigestSentAt: now,
      );

      final json = pref.toJson();
      expect(json['userId'], 10);
      expect(json['email'], 'albert@peggy.app');
      expect(json['monthlyDigestEnabled'], true);
      expect(json['budgetAlertsEnabled'], false);
      expect(json['billRemindersEnabled'], true);
      expect(json['preferredCurrency'], 'IDR');
      expect(json['lastDigestSentAt'], now.toIso8601String());

      final restored = UserEmailPreference.fromJson(json);
      expect(restored.userId, 10);
      expect(restored.email, 'albert@peggy.app');
      expect(restored.monthlyDigestEnabled, true);
      expect(restored.budgetAlertsEnabled, false);
      expect(restored.preferredCurrency, 'IDR');
      expect(restored.lastDigestSentAt, now);
    });

    test('copyWith updates only specified properties', () {
      const pref = UserEmailPreference(
        userId: 1,
        email: 'original@peggy.app',
        monthlyDigestEnabled: true,
      );

      final updated = pref.copyWith(
        email: 'new@peggy.app',
        monthlyDigestEnabled: false,
      );

      expect(updated.userId, 1);
      expect(updated.email, 'new@peggy.app');
      expect(updated.monthlyDigestEnabled, false);
      expect(updated.budgetAlertsEnabled, true);
    });
  });

  group('CategorySpend and MonthlyDigest Model Tests', () {
    test('CategorySpend parses amounts and percentages accurately', () {
      final json = {
        'categoryName': 'Groceries',
        'amount': 2500000.0,
        'percentage': 45.5,
        'transactionCount': 7,
      };

      final cat = CategorySpend.fromJson(json);
      expect(cat.categoryName, 'Groceries');
      expect(cat.amount, 2500000.0);
      expect(cat.percentage, 45.5);
      expect(cat.transactionCount, 7);

      final out = cat.toJson();
      expect(out['categoryName'], 'Groceries');
      expect(out['amount'], 2500000.0);
    });

    test('MonthlyDigest parses nested metrics and arrays correctly', () {
      final json = {
        'userId': 42,
        'userEmail': 'jane@peggy.app',
        'displayName': 'Jane Doe',
        'yearMonth': '2026-09',
        'periodTitle': 'September 2026',
        'currency': 'IDR',
        'totalIncome': 10000000.0,
        'totalExpense': 3000000.0,
        'netSavings': 7000000.0,
        'savingsRate': 70.0,
        'financialHealthScore': 90,
        'financialHealthBadge': 'Super Saver',
        'topCategories': [
          {
            'categoryName': 'Dining Out',
            'amount': 1500000.0,
            'percentage': 50.0,
            'transactionCount': 4,
          }
        ],
        'actionableTips': ['Automate your savings', 'Keep spending under budget'],
        'keyInsightSummary': 'Outstanding performance in September!',
      };

      final digest = MonthlyDigest.fromJson(json);
      expect(digest.userId, 42);
      expect(digest.userEmail, 'jane@peggy.app');
      expect(digest.periodTitle, 'September 2026');
      expect(digest.totalIncome, 10000000.0);
      expect(digest.totalExpense, 3000000.0);
      expect(digest.netSavings, 7000000.0);
      expect(digest.savingsRate, 70.0);
      expect(digest.financialHealthScore, 90);
      expect(digest.financialHealthBadge, 'Super Saver');
      expect(digest.topCategories.length, 1);
      expect(digest.topCategories.first.categoryName, 'Dining Out');
      expect(digest.actionableTips.length, 2);
      expect(digest.keyInsightSummary, 'Outstanding performance in September!');
    });
  });
}
