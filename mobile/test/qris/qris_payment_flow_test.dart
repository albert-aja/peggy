import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/domain/services/bank_launcher_service.dart';
import 'package:peggy/domain/services/qris_parser.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('QRIS & Bank Deep Linking Integration Flow', () {
    final bankService = BankLauncherService();

    test('End-to-end QRIS destructuring to Bank App resolution', () {
      // 000201
      // 010212
      // 2646 (subtag 00: 13 chars 'ID.CO.MANDIRI' -> 17 chars, subtag 01: 18 chars '936000140112345678' -> 22 chars, subtag 02: 03 chars 'UMI' -> 7 chars. 17+22+7=46)
      // 52045411 (MCC: 5411 Groceries -> Food)
      // 5303360 (Currency: IDR)
      // 540550000 (Amount: 50000)
      // 5802ID
      // 5914Alfamart Tebet (14 chars)
      // 6007Jakarta (7 chars)
      // 6304EEEE
      const rawMandiriQris =
          '000201'
          '010212'
          '26460013ID.CO.MANDIRI01189360001401123456780203UMI'
          '52045411'
          '5303360'
          '540550000'
          '5802ID'
          '5914Alfamart Tebet'
          '6007Jakarta'
          '6304EEEE';

      final qris = QrisParser.parseQris(rawMandiriQris);

      expect(qris.isValid, isTrue);
      expect(qris.isDynamic, isTrue);
      expect(qris.merchantName, 'Alfamart Tebet');
      expect(qris.amount, 50000.0);
      expect(qris.acquirerName, 'Bank Mandiri');
      expect(qris.acquirerInstitutionId, 'inst_mandiri');
      expect(qris.getSuggestedCategory(), 'Food');

      // Match against user pockets
      final userPockets = [
        const Pocket(id: '1', name: 'Cash Wallet', type: PocketType.cash, balance: 200000),
        const Pocket(id: '2', name: 'Mandiri Tabungan', type: PocketType.bank, balance: 1500000, institutionId: 'inst_mandiri'),
        const Pocket(id: '3', name: 'BCA Utama', type: PocketType.bank, balance: 3000000, institutionId: 'inst_bca'),
      ];

      final matchedPocket = userPockets.firstWhere(
        (p) => p.institutionId == qris.acquirerInstitutionId,
      );
      expect(matchedPocket.id, '2');
      expect(matchedPocket.name, 'Mandiri Tabungan');

      // Resolve Bank App for matched pocket
      final bankApp = bankService.getAppForInstitution(matchedPocket.institutionId);
      expect(bankApp, isNotNull);
      expect(bankApp!.displayName, 'Livin by Mandiri');
      expect(bankApp.androidPackage, 'id.co.bankmandiri.livin');
      expect(bankApp.shortName, 'Mandiri');
    });

    test('Clipboard payment details formatting', () async {
      String? copiedClipboardText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall methodCall) async {
          if (methodCall.method == 'Clipboard.setData') {
            copiedClipboardText = (methodCall.arguments as Map)['text'] as String?;
            return null;
          }
          return null;
        },
      );

      await bankService.copyPaymentDetails(amount: 85000, merchant: 'Starbucks Coffee');

      expect(copiedClipboardText, '85000');
    });
  });
}
