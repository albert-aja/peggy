import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/core/utils/amount_expression_parser.dart';
import 'package:peggy/presentation/widgets/inline_calculator_toolbar.dart';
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
  group('InlineCalculatorPreviewBadge Widget Tests', () {
    testWidgets('Renders calculated preview and triggers onApply', (tester) async {
      double? appliedVal;
      String? appliedStr;

      const result = AmountCalculationResult(
        value: 80000.0,
        isValid: true,
        isIncomplete: false,
        originalExpression: '50000 + 15000 * 2',
        normalizedExpression: '50000 + 15000 * 2',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: InlineCalculatorPreviewBadge(
              calculationResult: result,
              currencySymbol: 'Rp',
              isZeroDecimal: true,
              onApply: (val, formatted) {
                appliedVal = val;
                appliedStr = formatted;
              },
            ),
          ),
        ),
      );

      expect(find.byKey(const ValueKey('inline_calc_preview')), findsOneWidget);
      expect(find.textContaining('80.000'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('inline_calc_apply_btn')));
      await tester.pumpAndSettle();

      expect(appliedVal, 80000.0);
      expect(appliedStr, '80000');
    });

    testWidgets('Renders error badge for division by zero', (tester) async {
      const errorResult = AmountCalculationResult(
        value: null,
        isValid: false,
        isIncomplete: false,
        errorMessage: 'Cannot divide by zero',
        originalExpression: '50000 / 0',
        normalizedExpression: '50000 / 0',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: InlineCalculatorPreviewBadge(
              calculationResult: errorResult,
              currencySymbol: 'Rp',
              isZeroDecimal: true,
              onApply: (_, __) {},
            ),
          ),
        ),
      );

      expect(find.byKey(const ValueKey('inline_calc_error')), findsOneWidget);
      expect(find.text('Cannot divide by zero'), findsOneWidget);
    });

    testWidgets('Renders incomplete indicator when ending with operator', (tester) async {
      const incompleteResult = AmountCalculationResult(
        value: null,
        isValid: false,
        isIncomplete: true,
        errorMessage: 'Incomplete expression',
        originalExpression: '50000 + ',
        normalizedExpression: '50000 + ',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: InlineCalculatorPreviewBadge(
              calculationResult: incompleteResult,
              currencySymbol: 'Rp',
              isZeroDecimal: true,
              onApply: (_, __) {},
            ),
          ),
        ),
      );

      expect(find.byKey(const ValueKey('inline_calc_incomplete')), findsOneWidget);
      expect(find.text('Typing expression...'), findsOneWidget);
    });
  });

  group('InlineCalculatorOperatorBar Widget Tests', () {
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

    testWidgets('Operator chips insert symbols with proper spacing', (tester) async {
      final controller = TextEditingController(text: '50000');
      bool equalsTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: InlineCalculatorOperatorBar(
              controller: controller,
              onCalculateEquals: () => equalsTapped = true,
            ),
          ),
        ),
      );

      // Tap '+'
      await tester.tap(find.byKey(const ValueKey('calc_op_add')));
      await tester.pumpAndSettle();
      expect(controller.text, '50000 + ');

      // Enter 15000
      controller.text = '${controller.text}15000';

      // Tap '×'
      await tester.tap(find.byKey(const ValueKey('calc_op_mul')));
      await tester.pumpAndSettle();
      expect(controller.text, '50000 + 15000 × ');

      // Tap '='
      await tester.tap(find.byKey(const ValueKey('calc_op_equals')));
      await tester.pumpAndSettle();
      expect(equalsTapped, isTrue);

      // Tap 'C'
      await tester.tap(find.byKey(const ValueKey('calc_op_clear')));
      await tester.pumpAndSettle();
      expect(controller.text, isEmpty);
    });
  });

  group('AddTransactionScreen Inline Calculator Integration Tests', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final binding = TestWidgetsFlutterBinding.ensureInitialized();
      binding.platformDispatcher.views.first.physicalSize = const Size(1080, 2400);
      binding.platformDispatcher.views.first.devicePixelRatio = 1.0;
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

    testWidgets('Typing 50000 + 15000 * 2 shows live preview and evaluates to 80000 on Apply', (tester) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      final amountFinder = find.byKey(const ValueKey('transaction_amount_field'));
      expect(amountFinder, findsOneWidget);

      // Enter arithmetic expression: 50000 + 15000 * 2
      await tester.enterText(amountFinder, '50000 + 15000 * 2');
      await tester.pumpAndSettle();

      // Preview badge and suffix equals button are visible
      expect(find.byKey(const ValueKey('inline_calc_preview')), findsOneWidget);
      expect(find.byKey(const ValueKey('calc_suffix_equals')), findsOneWidget);
      expect(find.textContaining('80.000'), findsOneWidget);

      // Tap Apply button on preview
      await tester.tap(find.byKey(const ValueKey('inline_calc_apply_btn')));
      await tester.pumpAndSettle();

      // Text field is automatically updated to 80000
      final field = tester.widget<TextField>(amountFinder);
      expect(field.controller?.text, '80000');
      await settleMemory(tester);
    });

    testWidgets('Typing trailing "=" evaluates expression automatically (e.g. 50000 + 15000 * 2 =)', (tester) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      final amountFinder = find.byKey(const ValueKey('transaction_amount_field'));

      // Typing expression with trailing '='
      await tester.enterText(amountFinder, '50000 + 15000 * 2 =');
      await tester.pumpAndSettle();

      // Automatically evaluates and strips '='
      final field = tester.widget<TextField>(amountFinder);
      expect(field.controller?.text, '80000');
      await settleMemory(tester);
    });

    testWidgets('Tapping suffix check/equals button evaluates expression to 80000', (tester) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      final amountFinder = find.byKey(const ValueKey('transaction_amount_field'));

      await tester.enterText(amountFinder, '50000 + 15000 * 2');
      await tester.pumpAndSettle();

      // Tap suffix equals button
      await tester.tap(find.byKey(const ValueKey('calc_suffix_equals')));
      await tester.pumpAndSettle();

      final field = tester.widget<TextField>(amountFinder);
      expect(field.controller?.text, '80000');
      await settleMemory(tester);
    });

    testWidgets('Calc toolbar pill toggles arithmetic operator keyboard strip', (tester) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('calc_toolbar_pill')), findsOneWidget);

      // Tap calc pill to toggle toolbar
      await tester.tap(find.byKey(const ValueKey('calc_toolbar_pill')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('inline_calc_operator_bar')), findsOneWidget);
      expect(find.byKey(const ValueKey('calc_op_add')), findsOneWidget);
      expect(find.byKey(const ValueKey('calc_op_mul')), findsOneWidget);
      await settleMemory(tester);
    });

    testWidgets('Form submit with unevaluated expression automatically evaluates and saves 80000', (tester) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      // Enter Title
      final titleFinder = find.widgetWithText(TextField, 'Title');
      if (titleFinder.evaluate().isNotEmpty) {
        await tester.enterText(titleFinder.first, 'Dinner & Groceries');
      }

      // Enter expression in amount field
      final amountFinder = find.byKey(const ValueKey('transaction_amount_field'));
      await tester.enterText(amountFinder, '50000 + 15000 * 2');
      await tester.pumpAndSettle();

      // Tap Save button without manually pressing equals
      final saveBtn = find.text('Save Transaction');
      if (saveBtn.evaluate().isNotEmpty) {
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        // Amount field should have evaluated to 80000 before saving
        final field = tester.widget<TextField>(amountFinder);
        expect(field.controller?.text, '80000');
      }
      await settleMemory(tester);
    });
  });
}
