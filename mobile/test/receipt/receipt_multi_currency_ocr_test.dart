import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/domain/services/receipt_ocr_service.dart';

void main() {
  late ReceiptOcrService ocrService;

  setUp(() {
    ocrService = ReceiptOcrService();
  });

  group('Foreign Multi-Currency Receipt Auto-Detection Tests', () {
    test(r'Detects Singapore Dollar (S$) receipt slip', () {
      const receipt = '''
      TOAST BOX MARINA BAY SANDS
      10 BAYFRONT AVENUE
      SINGAPORE 018956
      18/10/2026 09:42
      Kaya Toast Set      S\$ 6.20
      Kopi O Kosong       S\$ 2.40
      Laksa Noodle Soup   S\$ 8.90
      Subtotal            S\$ 17.50
      GST 9%              S\$ 1.58
      TOTAL:              S\$ 19.08
      VISA PAYMENT
      ''';

      final result = ocrService.parseReceiptText(receipt);
      expect(result.merchantName, 'TOAST BOX MARINA BAY SANDS');
      expect(result.amount, 19.08);
      expect(result.currency, 'SGD');
      expect(result.currencySymbol, r'S$');
      expect(result.isForeignCurrency, isTrue);
      expect(result.date, DateTime(2026, 10, 18));
    });

    test(r'Detects United States Dollar (US$) receipt slip', () {
      const receipt = '''
      BLUE BOTTLE COFFEE
      NEW YORK NY 10001
      10/21/2026 14:15
      1 Bella Donovan     US\$ 4.75
      1 Liege Waffle      US\$ 5.50
      Tax                 US\$ 0.91
      GRAND TOTAL:        US\$ 11.16
      Mastercard Ending 4412
      ''';

      final result = ocrService.parseReceiptText(receipt);
      expect(result.merchantName, 'BLUE BOTTLE COFFEE');
      expect(result.amount, 11.16);
      expect(result.currency, 'USD');
      expect(result.currencySymbol, r'US$');
      expect(result.isForeignCurrency, isTrue);
    });

    test('Detects generic Dollar (\$) receipt slip as USD', () {
      const receipt = '''
      APPLE STORE SOHO
      NEW YORK
      2026-10-22
      USB-C Cable        \$ 19.00
      Adapter            \$ 29.00
      TOTAL AMOUNT:      \$ 48.00
      ''';

      final result = ocrService.parseReceiptText(receipt);
      expect(result.merchantName, 'APPLE STORE SOHO');
      expect(result.amount, 48.00);
      expect(result.currency, 'USD');
      expect(result.isForeignCurrency, isTrue);
    });

    test('Detects Euro (€) receipt slip with European comma decimals', () {
      const receipt = '''
      CAFÉ DE FLORE
      172 BOULEVARD SAINT-GERMAIN
      75006 PARIS
      20/10/2026
      1 CROISSANT BEURRE       3,50 €
      1 CAFÉ CRÈME             6,50 €
      1 TARTE TATIN            8,50 €
      TOTAL TTC:              18,50 €
      PAIEMENT SANS CONTACT
      ''';

      final result = ocrService.parseReceiptText(receipt);
      expect(result.merchantName, 'CAFÉ DE FLORE');
      expect(result.amount, 18.50);
      expect(result.currency, 'EUR');
      expect(result.currencySymbol, '€');
      expect(result.isForeignCurrency, isTrue);
    });

    test('Detects Japanese Yen (¥ / 円) receipt slip', () {
      const receipt = '''
      7-ELEVEN SHIBUYA TOKYO
      2026-10-19 18:30
      ツナマヨおにぎり       ¥ 160
      緑茶 500ML            ¥ 140
      ミックスサンド         ¥ 320
      消費税 8%             ¥ 50
      合計:                 ¥ 670
      CASH PAYMENT
      ''';

      final result = ocrService.parseReceiptText(receipt);
      expect(result.merchantName, '7-ELEVEN SHIBUYA TOKYO');
      expect(result.amount, 670.0);
      expect(result.currency, 'JPY');
      expect(result.currencySymbol, '¥');
      expect(result.isForeignCurrency, isTrue);
    });

    test('Detects British Pound (£) receipt slip', () {
      const receipt = '''
      PRET A MANGER
      PICCADILLY LONDON
      23/10/2026
      Ham & Greve Baguette     £ 4.85
      Flat White               £ 3.65
      TOTAL AMOUNT:            £ 8.50
      BARCLAYCARD
      ''';

      final result = ocrService.parseReceiptText(receipt);
      expect(result.merchantName, 'PRET A MANGER');
      expect(result.amount, 8.50);
      expect(result.currency, 'GBP');
      expect(result.currencySymbol, '£');
      expect(result.isForeignCurrency, isTrue);
    });

    test('Detects Malaysian Ringgit (RM) receipt slip', () {
      const receipt = '''
      VILLAGE PARK RESTAURANT
      DAMANSARA UTAMA SELANGOR
      24/10/2026 12:45
      Nasi Lemak Ayam Goreng    RM 14.50
      Teh Tarik Panas           RM 4.20
      Cendol                    RM 6.70
      TOTAL AMOUNT:             RM 25.40
      DUITNOW QR
      ''';

      final result = ocrService.parseReceiptText(receipt);
      expect(result.merchantName, 'VILLAGE PARK RESTAURANT');
      expect(result.amount, 25.40);
      expect(result.currency, 'MYR');
      expect(result.currencySymbol, 'RM');
      expect(result.isForeignCurrency, isTrue);
    });

    test(r'Detects Australian Dollar (A$) receipt slip', () {
      const receipt = '''
      LUNE CROISSANTERIE
      COLLINS ST MELBOURNE
      24/10/2026
      Traditional Croissant    A\$ 7.20
      Almond Croissant         A\$ 11.50
      Magic Coffee             A\$ 5.50
      TOTAL PAYABLE:           A\$ 24.20
      EFTPOS
      ''';

      final result = ocrService.parseReceiptText(receipt);
      expect(result.merchantName, 'LUNE CROISSANTERIE');
      expect(result.amount, 24.20);
      expect(result.currency, 'AUD');
      expect(result.currencySymbol, r'A$');
      expect(result.isForeignCurrency, isTrue);
    });

    test('Detects Thai Baht (฿) receipt slip', () {
      const receipt = '''
      AFTER YOU DESSERT CAFE
      SIAM PARAGON BANGKOK
      2026-10-25
      Shibuya Honey Toast     ฿ 265
      Baby Kakigori           ฿ 185
      TOTAL DUE:              ฿ 450
      PromptPay
      ''';

      final result = ocrService.parseReceiptText(receipt);
      expect(result.merchantName, 'AFTER YOU DESSERT CAFE');
      expect(result.amount, 450.0);
      expect(result.currency, 'THB');
      expect(result.currencySymbol, '฿');
      expect(result.isForeignCurrency, isTrue);
    });

    test('Retains Indonesian Rupiah (Rp) as domestic currency (not foreign)', () {
      const receipt = '''
      STARBUCKS COFFEE INDONESIA
      GRAND INDONESIA JAKARTA
      17/10/2026 10:15
      Caffe Latte 1L         58.000
      1x Croissant           25.000
      PB1 10%                 8.300
      TOTAL BAYAR: Rp 91.300
      Payment: QRIS BCA
      ''';

      final result = ocrService.parseReceiptText(receipt);
      expect(result.merchantName, 'STARBUCKS COFFEE INDONESIA');
      expect(result.amount, 91300.0);
      expect(result.currency, 'IDR');
      expect(result.currencySymbol, 'Rp');
      expect(result.isForeignCurrency, isFalse);
    });

    test('Infers currency from regional city header when symbol omitted from total line', () {
      const receipt = '''
      BOON TONG KEE SINGAPORE
      WHAMPOA WEST
      2026-10-16
      Hainanese Chicken Rice 8.50
      Barley Drink 2.50
      TOTAL DUE: 11.00
      ''';

      final result = ocrService.parseReceiptText(receipt);
      expect(result.currency, 'SGD');
      expect(result.isForeignCurrency, isTrue);
      expect(result.amount, 11.00);
    });
  });
}
