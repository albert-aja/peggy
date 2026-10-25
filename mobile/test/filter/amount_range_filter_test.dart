import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:peggy/core/utils/currency_amount_helper.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/widgets/amount_range_filter_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (MethodCall methodCall) async => null,
    );
    SharedPreferences.setMockInitialValues({});
  });

  group('CurrencyAmountHelper Unit Tests', () {
    test('getSymbol returns appropriate symbol for known and unknown currencies', () {
      expect(CurrencyAmountHelper.getSymbol('IDR'), 'Rp');
      expect(CurrencyAmountHelper.getSymbol('USD'), r'$');
      expect(CurrencyAmountHelper.getSymbol('EUR'), '€');
      expect(CurrencyAmountHelper.getSymbol('JPY'), '¥');
      expect(CurrencyAmountHelper.getSymbol('SGD'), r'S$');
      expect(CurrencyAmountHelper.getSymbol('XYZ'), 'XYZ');
    });

    test('isZeroDecimal correctly identifies zero-decimal currencies', () {
      expect(CurrencyAmountHelper.isZeroDecimal('IDR'), isTrue);
      expect(CurrencyAmountHelper.isZeroDecimal('JPY'), isTrue);
      expect(CurrencyAmountHelper.isZeroDecimal('KRW'), isTrue);
      expect(CurrencyAmountHelper.isZeroDecimal('VND'), isTrue);
      expect(CurrencyAmountHelper.isZeroDecimal('USD'), isFalse);
      expect(CurrencyAmountHelper.isZeroDecimal('EUR'), isFalse);
    });

    test('formatAmount formats zero-decimal and non-zero-decimal numbers correctly', () {
      expect(CurrencyAmountHelper.formatAmount(50000, 'IDR', compact: true), 'Rp 50k');
      expect(CurrencyAmountHelper.formatAmount(1500000, 'IDR', compact: true), 'Rp 1.5M');
      expect(CurrencyAmountHelper.formatAmount(25, 'USD', compact: true), r'$ 25');
      expect(CurrencyAmountHelper.formatAmount(2500000, 'USD', compact: true), r'$ 2.5M');
    });

    test('formatNominalPill formats cleanly without extraneous decimals', () {
      expect(CurrencyAmountHelper.formatNominalPill(50000, 'IDR'), '50.000');
      expect(CurrencyAmountHelper.formatNominalPill(100, 'USD'), '100');
      expect(CurrencyAmountHelper.formatNominalPill(10.5, 'USD'), '10.50');
    });

    test('getPresetRanges returns 4 logical tiers for IDR, USD, JPY', () {
      final idrPresets = CurrencyAmountHelper.getPresetRanges('IDR');
      expect(idrPresets.length, 4);
      expect(idrPresets[0].max, 50000);
      expect(idrPresets[1].min, 50000);
      expect(idrPresets[1].max, 250000);
      expect(idrPresets[2].min, 250000);
      expect(idrPresets[2].max, 1000000);
      expect(idrPresets[3].min, 1000000);

      expect(idrPresets[0].matches(25000), isTrue);
      expect(idrPresets[0].matches(75000), isFalse);
      expect(idrPresets[1].matches(100000), isTrue);
      expect(idrPresets[3].matches(2000000), isTrue);

      final usdPresets = CurrencyAmountHelper.getPresetRanges('USD');
      expect(usdPresets.length, 4);
      expect(usdPresets[0].max, 5);
      expect(usdPresets[3].min, 100);
    });

    test('getNominalPills provides distinct currency amounts', () {
      final idrPills = CurrencyAmountHelper.getNominalPills('IDR');
      expect(idrPills, containsAll([50000.0, 100000.0, 500000.0]));

      final usdPills = CurrencyAmountHelper.getNominalPills('USD');
      expect(usdPills, containsAll([5.0, 20.0, 50.0]));
    });

    test('getSliderConfig produces valid bounds and steps', () {
      final idrConfig = CurrencyAmountHelper.getSliderConfig('IDR');
      expect(idrConfig.min, 0.0);
      expect(idrConfig.max, 2000000.0);
      expect(idrConfig.divisions, 40);

      final usdConfig = CurrencyAmountHelper.getSliderConfig('USD');
      expect(usdConfig.min, 0.0);
      expect(usdConfig.max, 200.0);
    });
  });

  group('AmountRangeFilterSheet Widget Tests', () {
    Widget buildTestHost({
      double? initialMin,
      double? initialMax,
      String? initialLabel,
      String currencyCode = 'IDR',
      void Function(AmountRangeResult?)? onResult,
    }) {
      final themeProvider = ThemeProvider();
      return ChangeNotifierProvider<ThemeProvider>.value(
        value: themeProvider,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => Center(
                child: ElevatedButton(
                  key: const ValueKey('open_filter_button'),
                  onPressed: () async {
                    final res = await AmountRangeFilterSheet.show(
                      ctx,
                      initialMin: initialMin,
                      initialMax: initialMax,
                      initialLabel: initialLabel,
                      currencyCode: currencyCode,
                    );
                    onResult?.call(res);
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('mounts and opens bottom sheet with preset chips', (tester) async {
      await tester.pumpWidget(buildTestHost());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('open_filter_button')));
      await tester.pumpAndSettle();

      expect(find.text('Amount Range Filter'), findsOneWidget);
      expect(find.byKey(const ValueKey('amount_preset_chip_all')), findsOneWidget);
      expect(find.byKey(const ValueKey('amount_preset_chip_< 50k')), findsOneWidget);
      expect(find.byKey(const ValueKey('amount_preset_chip_50k - 250k')), findsOneWidget);
      expect(find.byKey(const ValueKey('amount_preset_chip_250k - 1M')), findsOneWidget);
      expect(find.byKey(const ValueKey('amount_preset_chip_> 1M')), findsOneWidget);
      expect(find.byKey(const ValueKey('amount_range_slider')), findsOneWidget);
      expect(find.byKey(const ValueKey('amount_range_apply_button')), findsOneWidget);
    });

    testWidgets('tapping preset chip updates inputs and returns result on apply', (tester) async {
      AmountRangeResult? capturedResult;
      await tester.pumpWidget(buildTestHost(
        onResult: (r) => capturedResult = r,
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('open_filter_button')));
      await tester.pumpAndSettle();

      // Tap preset chip "50k - 250k"
      await tester.tap(find.byKey(const ValueKey('amount_preset_chip_50k - 250k')));
      await tester.pumpAndSettle();

      // Tap apply button
      await tester.tap(find.byKey(const ValueKey('amount_range_apply_button')));
      await tester.pumpAndSettle();

      expect(capturedResult, isNotNull);
      expect(capturedResult!.minAmount, 50000);
      expect(capturedResult!.maxAmount, 250000);
      expect(capturedResult!.label, '50k - 250k');
      expect(capturedResult!.isCleared, isFalse);
    });

    testWidgets('tapping Reset button clears min and max amounts', (tester) async {
      AmountRangeResult? capturedResult;
      await tester.pumpWidget(buildTestHost(
        initialMin: 50000,
        initialMax: 250000,
        initialLabel: '50k - 250k',
        onResult: (r) => capturedResult = r,
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('open_filter_button')));
      await tester.pumpAndSettle();

      // Tap Reset button
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();

      // Tap Apply
      await tester.tap(find.byKey(const ValueKey('amount_range_apply_button')));
      await tester.pumpAndSettle();

      expect(capturedResult, isNotNull);
      expect(capturedResult!.minAmount, isNull);
      expect(capturedResult!.maxAmount, isNull);
      expect(capturedResult!.isCleared, isTrue);
    });
  });
}
