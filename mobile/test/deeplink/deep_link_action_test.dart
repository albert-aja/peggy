import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/domain/models/deep_link_action.dart';

void main() {
  group('DeepLinkAction Parser & Generator Tests', () {
    test('Parse custom scheme QRIS payment URL', () {
      const raw = 'peggy://pay?qris=00020101021226460013ID.CO.MANDIRI&amount=50000';
      final action = DeepLinkAction.parse(raw);

      expect(action.type, DeepLinkType.qrisPay);
      expect(action.qris, '00020101021226460013ID.CO.MANDIRI');
      expect(action.amount, 50000.0);
      expect(action.destinationTitle, 'QRIS Bank Handoff');
    });

    test('Parse Universal Link referral join URL', () {
      const raw = 'https://peggy.app/join?ref=PEGGY-WINNER10';
      final action = DeepLinkAction.parse(raw);

      expect(action.type, DeepLinkType.referral);
      expect(action.referralCode, 'PEGGY-WINNER10');
      expect(action.destinationTitle, 'Referral & Rewards');
    });

    test('Parse transaction detail path with ID', () {
      const raw = 'peggy://tx/tx-guid-9988';
      final action = DeepLinkAction.parse(raw);

      expect(action.type, DeepLinkType.viewTransaction);
      expect(action.id, 'tx-guid-9988');
      expect(action.destinationTitle, 'Transaction Detail');
    });

    test('Parse create transaction with query params', () {
      const raw = 'peggy://tx/create?type=expense&amount=25000&category=Food&notes=Lunch';
      final action = DeepLinkAction.parse(raw);

      expect(action.type, DeepLinkType.createTransaction);
      expect(action.amount, 25000.0);
      expect(action.transactionType, 'expense');
      expect(action.category, 'Food');
      expect(action.notes, 'Lunch');
    });

    test('Parse goals tab parameter', () {
      const raw = 'https://peggy.app/goals?tab=shared';
      final action = DeepLinkAction.parse(raw);

      expect(action.type, DeepLinkType.viewGoal);
      expect(action.goalTab, 'shared');
    });

    test('Parse currency exchange pair', () {
      const raw = 'peggy://currency?from=EUR&to=IDR';
      final action = DeepLinkAction.parse(raw);

      expect(action.type, DeepLinkType.currency);
      expect(action.fromCurrency, 'EUR');
      expect(action.toCurrency, 'IDR');
    });

    test('Canonical URL roundtrip formatting', () {
      final action = DeepLinkAction.create(
        type: DeepLinkType.referral,
        params: {'code': 'PEGGY-TEST'},
      );

      expect(action.toCustomSchemeUri(), 'peggy://referral?code=PEGGY-TEST');
      expect(action.toUniversalLink(), 'https://peggy.app/join?code=PEGGY-TEST');
    });

    test('Gracefully handles empty or malformed URIs', () {
      final actionEmpty = DeepLinkAction.parse('');
      expect(actionEmpty.type, DeepLinkType.unknown);

      final actionNull = DeepLinkAction.parse(null);
      expect(actionNull.type, DeepLinkType.unknown);

      final actionUnknown = DeepLinkAction.parse('peggy://nonexistent/xyz');
      expect(actionUnknown.type, DeepLinkType.unknown);
    });
  });
}
