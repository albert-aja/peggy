import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/domain/services/qris_parser.dart';

void main() {
  group('QrisParser Destructuring Engine', () {
    test('Destructures Dynamic QRIS with BCA Acquirer, Amount, MCC and City', () {
      // 00 02 01
      // 01 02 12
      // 26 47 (subtag 00: 14 chars 'COM.BCA.WWW.01' -> 18 chars, subtag 01: 18 chars '936000020112345678' -> 22 chars, subtag 02: 03 chars 'UMI' -> 7 chars. 18+22+7=47)
      // 51 43 (subtag 00: 13 chars 'ID.OR.GPN.WWW' -> 17 chars, subtag 01: 15 chars 'ID1020023456789' -> 19 chars, subtag 02: 03 chars '000' -> 7 chars. 17+19+7=43)
      // 52 04 5812
      // 53 03 360
      // 54 06 125000
      // 58 02 ID
      // 59 13 Kopi Kenangan
      // 60 07 Jakarta
      // 61 05 12190
      // 62 15 (subtag 01: 11 chars 'INV20261018' -> 15 chars)
      // 63 04 A1B2
      const raw =
          '000201'
          '010212'
          '26470014COM.BCA.WWW.0101189360000201123456780203UMI'
          '51430013ID.OR.GPN.WWW0115ID10200234567890203000'
          '52045812'
          '5303360'
          '5406125000'
          '5802ID'
          '5913Kopi Kenangan'
          '6007Jakarta'
          '610512190'
          '62150111INV20261018'
          '6304A1B2';

      final qris = QrisParser.parseQris(raw);

      expect(qris.isValid, isTrue);
      expect(qris.isDynamic, isTrue);
      expect(qris.isStatic, isFalse);
      expect(qris.merchantName, 'Kopi Kenangan');
      expect(qris.merchantCity, 'Jakarta');
      expect(qris.postalCode, '12190');
      expect(qris.amount, 125000.0);
      expect(qris.currency, 'IDR');
      expect(qris.mcc, '5812');
      expect(qris.getSuggestedCategory(), 'Food');
      expect(qris.acquirerName, 'Bank Central Asia (BCA)');
      expect(qris.acquirerInstitutionId, 'inst_bca');
      expect(qris.billNumber, 'INV20261018');
      expect(qris.guid, 'COM.BCA.WWW.01');
    });

    test('Destructures Static QRIS with GoPay Acquirer and Transport category', () {
      // 00 02 01
      // 01 02 11
      // 26 48 (subtag 00: 15 chars 'ID.CO.GOPAY.APP' -> 19 chars, subtag 01: 18 chars '936009140000000000' -> 22 chars, subtag 02: 03 chars 'UMI' -> 7 chars. 19+22+7=48)
      // 52 04 4121
      // 53 03 360
      // 58 02 ID
      // 59 14 Blue Bird Taxi
      // 60 08 Surabaya
      // 63 04 CCCC
      const raw =
          '000201'
          '010211'
          '26480015ID.CO.GOPAY.APP01189360091400000000000203UMI'
          '52044121'
          '5303360'
          '5802ID'
          '5914Blue Bird Taxi'
          '6008Surabaya'
          '6304CCCC';

      final qris = QrisParser.parseQris(raw);

      expect(qris.isValid, isTrue);
      expect(qris.isDynamic, isFalse);
      expect(qris.isStatic, isTrue);
      expect(qris.amount, isNull);
      expect(qris.merchantName, 'Blue Bird Taxi');
      expect(qris.merchantCity, 'Surabaya');
      expect(qris.acquirerName, 'GoPay');
      expect(qris.acquirerInstitutionId, 'inst_gopay');
      expect(qris.getSuggestedCategory(), 'Transport');
    });

    test('Handles fallback delimited QR without throwing', () {
      final qris = QrisParser.parseQris('Starbucks Coffee|55000');
      expect(qris.isValid, isTrue);
      expect(qris.merchantName, 'Starbucks Coffee');
      expect(qris.amount, 55000.0);
      expect(qris.getSuggestedCategory(), 'Food');
    });
  });
}
