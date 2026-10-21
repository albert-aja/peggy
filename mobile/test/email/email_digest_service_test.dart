import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/domain/entities/email_digest_model.dart';
import 'package:peggy/domain/services/email_digest_service.dart';

void main() {
  group('EmailDigestService Tests', () {
    test('getPreferences returns default user preferences on fallback', () async {
      final service = EmailDigestService();
      final pref = await service.getPreferences();

      expect(pref, isNotNull);
      expect(pref.monthlyDigestEnabled, isTrue);
      expect(pref.preferredCurrency, 'IDR');
    });

    test('previewDigest builds structured monthly digest with fallback KPIs', () async {
      final service = EmailDigestService();
      final digest = await service.previewDigest(yearMonth: '2026-09');

      expect(digest, isNotNull);
      expect(digest.yearMonth, '2026-09');
      expect(digest.totalIncome, greaterThan(0));
      expect(digest.totalExpense, greaterThan(0));
      expect(digest.netSavings, greaterThan(0));
      expect(digest.savingsRate, greaterThan(0));
      expect(digest.financialHealthScore, inInclusiveRange(1, 100));
      expect(digest.topCategories, isNotEmpty);
      expect(digest.actionableTips, isNotEmpty);
    });

    test('sendDigestEmail succeeds in mock simulation mode', () async {
      final service = EmailDigestService();
      final success = await service.sendDigestEmail(
        yearMonth: '2026-09',
        targetEmail: 'test@peggy.app',
      );

      expect(success, isTrue);
    });
  });
}
