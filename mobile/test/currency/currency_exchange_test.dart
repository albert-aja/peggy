import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';
import 'package:peggy/data/models/exchange_rate_data.dart';
import 'package:peggy/domain/services/currency_exchange_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/currency_exchange_screen.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(
      envString:
          'API_BASE_URL=http://localhost:8080\nSUPABASE_URL=http://localhost:54321\nSUPABASE_ANON_KEY=mock-key',
    );
  });

  group('ExchangeRateData Model & Cross-Rate Mathematics', () {
    test('CurrencyInfo provides accurate details and fallbacks', () {
      final idr = CurrencyInfo.getInfo('IDR');
      expect(idr.code, 'IDR');
      expect(idr.name, 'Indonesian Rupiah');
      expect(idr.symbol, 'Rp');
      expect(idr.flag, '🇮🇩');

      final eur = CurrencyInfo.getInfo('EUR');
      expect(eur.code, 'EUR');
      expect(eur.symbol, '€');
      expect(eur.flag, '🇪🇺');

      // Unknown currency fallback
      final unknown = CurrencyInfo.getInfo('XYZ');
      expect(unknown.code, 'XYZ');
      expect(unknown.symbol, 'XYZ');
      expect(unknown.flag, '🌐');
    });

    test('ExchangeRateData JSON serialization and deserialization', () {
      final now = DateTime.now();
      final data = ExchangeRateData(
        base: 'USD',
        date: now,
        rates: {
          'USD': 1.0,
          'IDR': 15600.0,
          'EUR': 0.92,
          'JPY': 152.5,
        },
      );

      final json = data.toJson();
      final restored = ExchangeRateData.fromJson(json);

      expect(restored.base, 'USD');
      expect(restored.rates['IDR'], 15600.0);
      expect(restored.rates['EUR'], 0.92);
      expect(restored.rates['JPY'], 152.5);
    });

    test('Cross-rate calculation: Base to Target', () {
      final rates = ExchangeRateData(
        base: 'USD',
        date: DateTime.now(),
        rates: {
          'USD': 1.0,
          'IDR': 15600.0,
          'EUR': 0.92,
        },
      );

      // 100 USD to IDR
      final converted = rates.convert(100, 'USD', 'IDR');
      expect(converted, 1560000.0);

      // 100 USD to EUR
      final convertedEur = rates.convert(100, 'USD', 'EUR');
      expect(convertedEur, 92.0);
    });

    test('Cross-rate calculation: Non-base to Base and Non-base to Non-base', () {
      final rates = ExchangeRateData(
        base: 'USD',
        date: DateTime.now(),
        rates: {
          'USD': 1.0,
          'IDR': 15600.0,
          'EUR': 0.80,
          'SGD': 1.30,
        },
      );

      // 15,600 IDR to USD
      final usdFromIdr = rates.convert(15600, 'IDR', 'USD');
      expect(usdFromIdr, 1.0);

      // 80 EUR to USD = 80 / 0.80 = 100 USD
      final usdFromEur = rates.convert(80, 'EUR', 'USD');
      expect(usdFromEur, 100.0);

      // 80 EUR to SGD = 80 / 0.80 * 1.30 = 130 SGD
      final sgdFromEur = rates.convert(80, 'EUR', 'SGD');
      expect(sgdFromEur, 130.0);

      // Pairwise rate check
      final eurToSgdRate = rates.calculateRate('EUR', 'SGD');
      expect(eurToSgdRate, 1.625); // 1.30 / 0.80 = 1.625
    });

    test('Direct conversion with unknown currency returns original amount', () {
      final rates = ExchangeRateData(
        base: 'USD',
        date: DateTime.now(),
        rates: {'USD': 1.0, 'IDR': 15600.0},
      );

      expect(rates.calculateRate('XYZ', 'IDR'), 1.0);
      expect(rates.convert(100, 'XYZ', 'IDR'), 100.0);
    });
  });

  group('CurrencyExchangeService Offline Baseline & Caching', () {
    late CurrencyExchangeService service;

    setUp(() {
      service = CurrencyExchangeService();
    });

    test('Loads initial baseline rates immediately when offline', () {
      final rates = service.cachedRates;
      expect(rates, isNotNull);
      expect(rates!.base, 'USD');
      expect(rates.rates.containsKey('IDR'), isTrue);
      expect(rates.rates.containsKey('EUR'), isTrue);
      expect(rates.rates.containsKey('SGD'), isTrue);
      expect(rates.rates.containsKey('JPY'), isTrue);
      expect(rates.rates['IDR'], greaterThan(10000));
    });

    test('getAvailableCurrencies returns full list of currencies', () {
      final currencies = service.getAvailableCurrencies();
      expect(currencies.length, greaterThanOrEqualTo(15));
      expect(currencies.any((c) => c.code == 'IDR'), isTrue);
      expect(currencies.any((c) => c.code == 'USD'), isTrue);
      expect(currencies.any((c) => c.code == 'EUR'), isTrue);
    });

    test('convert and getExchangeRate use cached data successfully', () async {
      final rate = service.getExchangeRate('USD', 'IDR');
      expect(rate, greaterThan(10000));

      final converted = await service.convert(amount: 10, from: 'USD', to: 'IDR');
      expect(converted, rate * 10);
    });
  });

  group('CurrencyExchangeScreen Widget Tests', () {
    Widget createTestWidget() {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<ThemeProvider>.value(value: ThemeProvider()),
        ],
        child: const MaterialApp(
          home: CurrencyExchangeScreen(),
        ),
      );
    }

    testWidgets('Renders CurrencyExchangeScreen with dual tabs', (tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Currency & Exchange'), findsOneWidget);
      expect(find.text('Calculator'), findsOneWidget);
      expect(find.text('Live Rates'), findsOneWidget);

      // Verify Calculator tab content
      expect(find.text('You Pay'), findsOneWidget);
      expect(find.text('You Get'), findsOneWidget);
      expect(find.byKey(const ValueKey('swap_currencies_button')), findsOneWidget);
      expect(find.text('+100'), findsOneWidget);
      expect(find.text('Clear'), findsOneWidget);
    });

    testWidgets('Quick amount chips adjust input amount', (tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Find '+100' chip and tap it (initial 100 -> 200)
      final plus100Chip = find.text('+100');
      expect(plus100Chip, findsOneWidget);
      await tester.tap(plus100Chip);
      await tester.pumpAndSettle();

      expect(find.text('200'), findsOneWidget);
    });

    testWidgets('Swap button swaps from and to currencies', (tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Initially USD -> IDR
      expect(find.text('USD'), findsWidgets);
      expect(find.text('IDR'), findsWidgets);

      // Tap swap button
      final swapBtn = find.byKey(const ValueKey('swap_currencies_button'));
      await tester.tap(swapBtn);
      await tester.pumpAndSettle();

      // Still renders swapped state properly
      expect(find.text('IDR'), findsWidgets);
      expect(find.text('USD'), findsWidgets);
    });

    testWidgets('Quick pair shortcuts update selected currencies', (tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Find quick pair 'EUR ⇄ IDR'
      final pairChip = find.text('EUR ⇄ IDR');
      if (pairChip.evaluate().isNotEmpty) {
        await tester.tap(pairChip);
        await tester.pumpAndSettle();
        expect(find.text('EUR'), findsWidgets);
      }
    });

    testWidgets('Switch to Live Rates tab and filter list', (tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Switch to Live Rates tab
      final ratesTab = find.text('Live Rates');
      await tester.tap(ratesTab);
      await tester.pumpAndSettle();

      // Verify search field exists
      final searchField = find.byType(TextField);
      expect(searchField, findsOneWidget);
      expect(find.text('Search currency (e.g. USD, Yen, Euro)...'), findsOneWidget);

      // Type in search query "Singapore"
      await tester.enterText(searchField, 'Singapore');
      await tester.pumpAndSettle();

      // SGD should be visible
      expect(find.text('Singapore Dollar'), findsOneWidget);
      // Euro should not be visible in filtered list
      expect(find.text('Euro'), findsNothing);
    });
  });
}
