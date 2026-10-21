import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/domain/services/merchant_service.dart';
import 'package:peggy/domain/services/receipt_ocr_service.dart';

void main() {
  late MerchantService merchantService;
  late ReceiptOcrService receiptOcrService;

  setUp(() {
    merchantService = MerchantService();
    receiptOcrService = ReceiptOcrService(merchantService: merchantService);
  });

  group('Merchant System & Bidirectional Auto-fill Tests', () {
    test('Infers correct category from known merchant names and keywords', () {
      expect(merchantService.inferCategoryForMerchant('Starbucks Coffee'), 'food');
      expect(merchantService.inferCategoryForMerchant('McDonalds BSD'), 'food');
      expect(merchantService.inferCategoryForMerchant('Gojek Ride'), 'transport');
      expect(merchantService.inferCategoryForMerchant('SPBU Pertamina'), 'transport');
      expect(merchantService.inferCategoryForMerchant('Tokopedia Official'), 'shopping');
      expect(merchantService.inferCategoryForMerchant('Shopee Indonesia'), 'shopping');
      expect(merchantService.inferCategoryForMerchant('Cinema XXI Plaza Senayan'), 'entertainment');
      expect(merchantService.inferCategoryForMerchant('Netflix Subscription'), 'entertainment');
      expect(merchantService.inferCategoryForMerchant('PLN Tagihan Listrik'), 'utilities');
      expect(merchantService.inferCategoryForMerchant('Apotek Kimia Farma'), 'health');
      expect(merchantService.inferCategoryForMerchant('Bibit Reksadana'), 'investment');
      expect(merchantService.inferCategoryForMerchant('Company Payroll PT Peggy'), 'salary');
    });

    test('Returns regional merchant suggestions for ID vs GLOBAL', () {
      final idFood = merchantService.getSuggestedMerchants(countryCode: 'ID', categoryId: 'food');
      expect(idFood.any((m) => m.name == 'Kopi Kenangan'), isTrue);
      expect(idFood.any((m) => m.name == 'Indomaret'), isTrue);

      final globalFood = merchantService.getSuggestedMerchants(countryCode: 'GLOBAL', categoryId: 'food');
      expect(globalFood.any((m) => m.name == 'Uber Eats'), isTrue);
      expect(globalFood.any((m) => m.name == 'Kopi Kenangan'), isFalse);
    });

    test('Searches merchants locally when query provided', () async {
      final results = await merchantService.searchMerchants('Gojek', countryCode: 'ID');
      expect(results, isNotEmpty);
      expect(results.first['name'], 'Gojek');
      expect(results.first['categoryId'], 'transport');
    });
  });

  group('Receipt OCR Parser Tests', () {
    test('Parses Indonesian receipt with merchant, date, amount, and category', () {
      const sample = '''
      STARBUCKS COFFEE INDONESIA
      Grand Indonesia, Jakarta
      17/10/2026 10:30
      1x Caramel Macchiato    58.000
      1x Croissant           25.000
      SUBTOTAL               83.000
      PB1 10%                 8.300
      TOTAL BAYAR: Rp 91.300
      Payment: QRIS BCA
      ''';

      final parsed = receiptOcrService.parseReceiptText(sample);
      expect(parsed.merchantName, 'STARBUCKS COFFEE INDONESIA');
      expect(parsed.amount, 91300.0);
      expect(parsed.date, DateTime(2026, 10, 17));
      expect(parsed.category, 'food');
    });

    test('Parses supermarket receipt correctly', () {
      const sample = '''
      INDOMARET POINT
      Jl. Sudirman No 12
      2026-10-15 15:45
      Susu Ultra 1L          22.500
      Roti Gandum            16.000
      TOTAL: 38.500
      ''';

      final parsed = receiptOcrService.parseReceiptText(sample);
      expect(parsed.merchantName, 'INDOMARET POINT');
      expect(parsed.amount, 38500.0);
      expect(parsed.date, DateTime(2026, 10, 15));
      expect(parsed.category, 'food');
    });
  });
}
