import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/domain/services/smart_merchant_normalizer.dart';

void main() {
  group('SmartMerchantNormalizer Regex Cleaner Tests', () {
    test('Cleans TRSF E-BANKING CR 23/10 98213 TOKOPEDIA WS to Tokopedia', () {
      const input = 'TRSF E-BANKING CR 23/10 98213 TOKOPEDIA WS';
      final clean = SmartMerchantNormalizer.clean(input);
      expect(clean, 'Tokopedia');

      final result = SmartMerchantNormalizer.normalize(input);
      expect(result.cleanName, 'Tokopedia');
      expect(result.categoryId, 'shopping');
      expect(result.matchedBrand, 'Tokopedia');
      expect(result.wasCleaned, isTrue);
      expect(result.removedNoise, contains('TRSF E-BANKING CR'));
      expect(result.removedNoise, contains('23/10'));
      expect(result.removedNoise, contains('98213'));
      expect(result.removedNoise, contains('WS'));
    });

    test('Cleans QRIS-KOPITIAM-BDG-01 to Kopitiam', () {
      const input = 'QRIS-KOPITIAM-BDG-01';
      final clean = SmartMerchantNormalizer.clean(input);
      expect(clean, 'Kopitiam');

      final result = SmartMerchantNormalizer.normalize(input);
      expect(result.cleanName, 'Kopitiam');
      expect(result.categoryId, 'food');
      expect(result.matchedBrand, 'Kopitiam');
      expect(result.wasCleaned, isTrue);
    });

    test('Cleans KlikBCA and myBCA bank statement patterns', () {
      // BCA QRIS Kopi Kenangan
      expect(
        SmartMerchantNormalizer.clean('QRIS 0001020304 KOPI KENANGAN JAKARTA'),
        'Kopi Kenangan',
      );

      // Indomaret
      expect(
        SmartMerchantNormalizer.clean('QRIS INDOMARET POINT PLAZA'),
        'Indomaret',
      );

      // Pertamina Gas Station
      expect(
        SmartMerchantNormalizer.clean('SPBU PERTAMINA KUNINGAN'),
        'Pertamina',
      );

      // Tokopedia payment
      expect(
        SmartMerchantNormalizer.clean('PEMBAYARAN TOKOPEDIA'),
        'Tokopedia',
      );
    });

    test('Cleans Mandiri and BRI statement lines', () {
      // Mandiri Livin Starbucks
      expect(
        SmartMerchantNormalizer.clean('QRIS STARBUCKS RESERVE'),
        'Starbucks',
      );

      // Tagihan Listrik PLN
      expect(
        SmartMerchantNormalizer.clean('TAGIHAN LISTRIK PLN'),
        'PLN Listrik',
      );

      // Topup GoPay
      expect(
        SmartMerchantNormalizer.clean('TOPUP GOPAY DRIVER'),
        'GoPay',
      );

      // BRI Alfamart
      expect(
        SmartMerchantNormalizer.clean('BELANJA ALFAMART CONDOMINIUM'),
        'Alfamart',
      );

      // KAI Access Ticket
      expect(
        SmartMerchantNormalizer.clean('TIKET KERETA KAI ACCESS'),
        'KAI Access',
      );

      // Apotek Kimia Farma
      expect(
        SmartMerchantNormalizer.clean('APOTEK KIMIA FARMA'),
        'Kimia Farma',
      );
    });

    test('Cleans arbitrary merchants not in brand catalog and formats title casing', () {
      // Arbitrary QRIS merchant with city terminal code
      expect(
        SmartMerchantNormalizer.clean('QRIS-WARUNG-BU-TINI-02'),
        'Warung Bu Tini',
      );

      // Arbitrary laundry shop with transfer noise
      expect(
        SmartMerchantNormalizer.clean('TRSF E-BANKING DB 15/09 LAUNDRY EXPRESS BDG'),
        'Laundry Express',
      );

      // PT Company name
      expect(
        SmartMerchantNormalizer.clean('GAJI BULANAN PT TEKNOLOGI'),
        'Gaji Bulanan PT Teknologi',
      );
    });

    test('Preserves bank fee and internal statement summary entries gracefully', () {
      expect(
        SmartMerchantNormalizer.clean('BIAYA ADM BULANAN'),
        'Biaya Adm Bulanan',
      );

      expect(
        SmartMerchantNormalizer.clean('SALDO AWAL'),
        'Saldo Awal',
      );
    });

    test('SmartTitleCase preserves acronyms and connector words', () {
      expect(
        SmartMerchantNormalizer.smartTitleCase('pt kai commuter jakarta'),
        'PT KAI Commuter Jakarta',
      );

      expect(
        SmartMerchantNormalizer.smartTitleCase('kfc mall kelapa gading'),
        'KFC Mall Kelapa Gading',
      );

      expect(
        SmartMerchantNormalizer.smartTitleCase('transfer dari albert untuk kopi'),
        'Transfer dari Albert untuk Kopi',
      );

      expect(
        SmartMerchantNormalizer.smartTitleCase("mcdonald's sarinah"),
        "McDonald's Sarinah",
      );
    });
  });
}
