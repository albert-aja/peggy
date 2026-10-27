import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/core/utils/currency_amount_helper.dart';
import 'package:peggy/data/models/exchange_rate_data.dart';
import 'package:peggy/domain/services/currency_exchange_service.dart';
import 'package:peggy/presentation/widgets/currency_conversion_scratchpad_sheet.dart';
import 'package:peggy/presentation/screens/add_transaction_screen.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
          (MethodCall call) async => null,
        );
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  Future<void> settleMemory(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(
          const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();
    }
  }
  group('CurrencyConversionResult Model Tests', () {
    test('Constructs result properly with note and defaults', () {
      const result = CurrencyConversionResult(
        foreignAmount: 25.0,
        foreignCurrency: 'USD',
        convertedAmount: 396250.0,
        targetCurrency: 'IDR',
        exchangeRate: 15850.0,
        bankFeePercent: 2.5,
        note: 'Paid USD 25 @ 1 USD = 15,850 IDR + 2.5% fee',
        appendToDescription: true,
      );

      expect(result.foreignAmount, 25.0);
      expect(result.foreignCurrency, 'USD');
      expect(result.convertedAmount, 396250.0);
      expect(result.targetCurrency, 'IDR');
      expect(result.exchangeRate, 15850.0);
      expect(result.bankFeePercent, 2.5);
      expect(result.appendToDescription, isTrue);
      expect(result.note, contains('Paid USD 25'));
    });
  });

  group('CurrencyConversionScratchpadSheet Widget Tests', () {
    setUp(() {
      final binding = TestWidgetsFlutterBinding.ensureInitialized();
      binding.platformDispatcher.views.first.physicalSize = const Size(1080, 2400);
      binding.platformDispatcher.views.first.devicePixelRatio = 1.0;
    });

    tearDown(() {
      final binding = TestWidgetsFlutterBinding.ensureInitialized();
      binding.platformDispatcher.views.first.resetPhysicalSize();
      binding.platformDispatcher.views.first.resetDevicePixelRatio();
    });

    testWidgets('Renders all core elements in scratchpad sheet', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CurrencyConversionScratchpadSheet(
              targetCurrency: 'IDR',
              initialForeignCurrency: 'SGD',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Header & subtitle
      expect(find.text('Currency Conversion Scratchpad'), findsOneWidget);
      expect(find.textContaining('Auto-converts foreign expense into IDR'), findsOneWidget);

      // Core widgets
      expect(find.byKey(const ValueKey('scratchpad_foreign_amount_field')), findsOneWidget);
      expect(find.byKey(const ValueKey('scratchpad_append_description_switch')), findsOneWidget);
      expect(find.byKey(const ValueKey('apply_scratchpad_button')), findsOneWidget);
      expect(find.text('CONVERTED LEDGER AMOUNT'), findsOneWidget);

      // Popular currency chips exist
      expect(find.byKey(const ValueKey('scratchpad_chip_USD')), findsOneWidget);
      expect(find.byKey(const ValueKey('scratchpad_chip_SGD')), findsOneWidget);
      expect(find.byKey(const ValueKey('scratchpad_chip_EUR')), findsOneWidget);
    });

    testWidgets('Switching foreign currency chip updates active selection', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CurrencyConversionScratchpadSheet(
              targetCurrency: 'IDR',
              initialForeignCurrency: 'SGD',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap USD chip
      await tester.tap(find.byKey(const ValueKey('scratchpad_chip_USD')));
      await tester.pumpAndSettle();

      expect(find.text('USD ➔ IDR'), findsOneWidget);
      expect(find.text('Foreign Expense Amount (USD)'), findsOneWidget);
    });

    testWidgets('Quick increment pills add to foreign amount', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CurrencyConversionScratchpadSheet(
              targetCurrency: 'IDR',
              initialForeignCurrency: 'USD',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap +10 pill
      await tester.tap(find.byKey(const ValueKey('scratchpad_inc_10')));
      await tester.pumpAndSettle();

      expect(find.text('10'), findsOneWidget);

      // Tap +20 pill
      await tester.tap(find.byKey(const ValueKey('scratchpad_inc_20')));
      await tester.pumpAndSettle();

      expect(find.text('30'), findsOneWidget);
    });

    testWidgets('Selecting bank fee adds markup percentage to calculation', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CurrencyConversionScratchpadSheet(
              targetCurrency: 'IDR',
              initialForeignCurrency: 'USD',
              initialForeignAmount: 100.0,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap 2.5% fee chip
      await tester.tap(find.byKey(const ValueKey('scratchpad_fee_2_5')));
      await tester.pumpAndSettle();

      expect(find.text('+2.5%'), findsWidgets);
      expect(find.textContaining('Base:'), findsOneWidget);
      expect(find.textContaining('Fee (2.5%):'), findsOneWidget);
    });

    testWidgets('Custom rate override recalculates converted amount', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CurrencyConversionScratchpadSheet(
              targetCurrency: 'IDR',
              initialForeignCurrency: 'USD',
              initialForeignAmount: 10.0,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Toggle custom rate
      await tester.tap(find.textContaining('Override with custom rate'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('scratchpad_custom_rate_field')), findsOneWidget);

      // Enter custom rate: 16000
      await tester.enterText(
        find.byKey(const ValueKey('scratchpad_custom_rate_field')),
        '16000',
      );
      await tester.pumpAndSettle();

      // 10 USD * 16000 = 160,000 IDR
      expect(find.textContaining('160'), findsWidgets);
    });

    testWidgets('Validation prevents apply with 0 or empty amount', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CurrencyConversionScratchpadSheet(
              targetCurrency: 'IDR',
              initialForeignCurrency: 'USD',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap apply without typing amount
      await tester.tap(find.byKey(const ValueKey('apply_scratchpad_button')));
      await tester.pumpAndSettle();

      expect(
        find.text('Please enter a valid foreign amount greater than 0.'),
        findsOneWidget,
      );
    });

    testWidgets('Valid apply pops sheet returning CurrencyConversionResult', (tester) async {
      CurrencyConversionResult? capturedResult;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () async {
                  capturedResult = await CurrencyConversionScratchpadSheet.show(
                    ctx,
                    targetCurrency: 'IDR',
                    initialForeignCurrency: 'SGD',
                    initialForeignAmount: 12.0,
                  );
                },
                child: const Text('Open Scratchpad'),
              ),
            ),
          ),
        ),
      );

      // Open sheet
      await tester.tap(find.text('Open Scratchpad'));
      await tester.pumpAndSettle();

      // Tap apply
      await tester.tap(find.byKey(const ValueKey('apply_scratchpad_button')));
      await tester.pumpAndSettle();

      expect(capturedResult, isNotNull);
      expect(capturedResult!.foreignAmount, 12.0);
      expect(capturedResult!.foreignCurrency, 'SGD');
      expect(capturedResult!.targetCurrency, 'IDR');
      expect(capturedResult!.convertedAmount, greaterThan(0));
      expect(capturedResult!.note, contains('Paid SGD 12'));
    });
  });

  group('AddTransactionScreen Scratchpad Integration Tests', () {
    setUp(() async {
      final binding = TestWidgetsFlutterBinding.ensureInitialized();
      binding.platformDispatcher.views.first.physicalSize = const Size(1080, 2400);
      binding.platformDispatcher.views.first.devicePixelRatio = 1.0;
      SharedPreferences.setMockInitialValues({});
      await AppDatabase().initInMemory();
    });

    tearDown(() async {
      final binding = TestWidgetsFlutterBinding.ensureInitialized();
      binding.platformDispatcher.views.first.resetPhysicalSize();
      binding.platformDispatcher.views.first.resetDevicePixelRatio();
      await AppDatabase().close();
    });

    Widget createTestApp() {
      return ChangeNotifierProvider<ThemeProvider>.value(
        value: ThemeProvider(),
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AddTransactionScreen(),
        ),
      );
    }

    testWidgets('AddTransactionScreen renders scratchpad suffix button and fx pill', (tester) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('currency_scratchpad_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('fx_scratchpad_pill')), findsOneWidget);
      await settleMemory(tester);
    });

    testWidgets('Tapping currency_scratchpad_button opens scratchpad and applies converted amount', (tester) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      // Tap suffix currency converter icon button
      await tester.tap(find.byKey(const ValueKey('currency_scratchpad_button')));
      await tester.pumpAndSettle();

      // Scratchpad sheet is now visible
      expect(find.text('Currency Conversion Scratchpad'), findsOneWidget);

      // Select USD chip
      await tester.tap(find.byKey(const ValueKey('scratchpad_chip_USD')));
      await tester.pumpAndSettle();

      // Enter 25 USD
      await tester.enterText(
        find.byKey(const ValueKey('scratchpad_foreign_amount_field')),
        '25',
      );
      await tester.pumpAndSettle();

      // Apply
      await tester.tap(find.byKey(const ValueKey('apply_scratchpad_button')));
      await tester.pumpAndSettle();

      // Converted amount is applied to transaction amount field
      final amountField = tester.widget<TextField>(
        find.byKey(const ValueKey('transaction_amount_field')),
      );
      expect(amountField.controller?.text, isNotEmpty);
      expect(double.tryParse(amountField.controller!.text) ?? 0, greaterThan(100000));

      // SnackBar shows conversion feedback
      expect(find.textContaining('Converted USD 25'), findsOneWidget);
      await settleMemory(tester);
    });

    testWidgets('Foreign receipt OCR scan auto-detects currency and presets Foreign Currency Scratchpad', (tester) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      // Tap Receipt OCR button
      await tester.tap(find.text('Receipt OCR'));
      await tester.pumpAndSettle();

      // Modal bottom sheet with quick sample chips appears
      expect(find.text(r'Singapore: Toast Box S$ 19.08'), findsOneWidget);

      // Tap Singapore quick sample receipt
      await tester.tap(find.text(r'Singapore: Toast Box S$ 19.08'));
      await tester.pumpAndSettle();

      // Title is auto-filled with merchant name
      final titleField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Title / Merchant'),
      );
      expect(titleField.controller?.text, 'TOAST BOX MARINA BAY SANDS');

      // Foreign Currency Scratchpad is automatically preset and opened
      expect(find.text('Currency Conversion Scratchpad'), findsOneWidget);

      // Foreign amount field is pre-filled with 19.08
      final foreignAmountField = tester.widget<TextField>(
        find.byKey(const ValueKey('scratchpad_foreign_amount_field')),
      );
      expect(foreignAmountField.controller?.text, '19.08');

      // Apply conversion
      await tester.tap(find.byKey(const ValueKey('apply_scratchpad_button')));
      await tester.pumpAndSettle();

      // Amount field has converted amount (e.g. > 150,000 IDR)
      final amountField = tester.widget<TextField>(
        find.byKey(const ValueKey('transaction_amount_field')),
      );
      expect(double.tryParse(amountField.controller!.text) ?? 0, greaterThan(150000));

      // SnackBar shows converted feedback with foreign currency
      expect(find.textContaining('Converted SGD 19.08'), findsOneWidget);
      await settleMemory(tester);
    });
  });
}
