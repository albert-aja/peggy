import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:peggy/presentation/screens/home_screen.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/providers/notification_provider.dart';
import 'package:peggy/presentation/providers/activity_provider.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (MethodCall methodCall) async => null,
    );
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(
      envString:
          'SUPABASE_URL=https://placeholder.supabase.co\nSUPABASE_ANON_KEY=placeholder-anon-key\nAPI_BASE_URL=http://localhost:8080\n',
    );
    try {
      await Supabase.initialize(
        url: 'https://placeholder.supabase.co',
        anonKey: 'placeholder-anon-key',
      );
    } catch (_) {
      // Already initialized
    }
  });

  Widget buildTestWidget() {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeProvider>.value(value: ThemeProvider()),
        ChangeNotifierProvider<NotificationProvider>.value(value: NotificationProvider()),
        ChangeNotifierProvider<ActivityProvider>.value(value: ActivityProvider()),
      ],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: Locale('en'),
        home: HomeScreen(),
      ),
    );
  }

  testWidgets('HomeScreen mounts and renders dashboard components', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.runAsync(() async {
      await tester.pumpWidget(buildTestWidget());
      await Future.delayed(const Duration(milliseconds: 500));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // 1. Balance Summary Card
    expect(find.text('Total Balance'), findsOneWidget);

    // 2. Quick Actions
    expect(find.text('Quick Actions'), findsOneWidget);
    expect(find.text('Expense'), findsWidgets);
    expect(find.text('Income'), findsWidgets);
    expect(find.text('Transfer'), findsOneWidget);
    expect(find.text('QRIS'), findsWidgets);

    // 3. Month Navigation
    expect(find.byIcon(Icons.chevron_left), findsWidgets);
    expect(find.byIcon(Icons.chevron_right), findsWidgets);

    // 4. Monthly Insights Preview
    expect(find.text('Monthly Overview'), findsOneWidget);

    // 5. Pockets Section
    expect(
      find.byWidgetPredicate((w) => w is Text && (w.data == 'Pockets' || w.data == 'All Pockets')),
      findsWidgets,
    );
  });

  testWidgets('HomeScreen month navigation updates month', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.runAsync(() async {
      await tester.pumpWidget(buildTestWidget());
      await Future.delayed(const Duration(milliseconds: 500));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Tap previous month
    final prevButton = find.byTooltip('Previous Month');
    expect(prevButton, findsOneWidget);
    await tester.tap(prevButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Since we moved to past month, "This Month" shortcut chip should appear
    expect(find.text('This Month'), findsOneWidget);

    // Tapping "This Month" returns to current month
    await tester.tap(find.text('This Month'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('This Month'), findsNothing);
  });

  testWidgets('HomeScreen filter chips toggle selection', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.runAsync(() async {
      await tester.pumpWidget(buildTestWidget());
      await Future.delayed(const Duration(milliseconds: 500));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Find and tap Income filter chip
    final incomeChip = find.byKey(const ValueKey('filter_chip_income'));
    expect(incomeChip, findsOneWidget);
    await tester.tap(incomeChip);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Find and tap Expense filter chip
    final expenseChip = find.byKey(const ValueKey('filter_chip_expense'));
    expect(expenseChip, findsOneWidget);
    await tester.tap(expenseChip);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Find and tap All filter chip
    final allChip = find.byKey(const ValueKey('filter_chip_all'));
    expect(allChip, findsOneWidget);
    await tester.tap(allChip);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Find and tap Category filter button
    final categoryFilterBtn = find.byKey(const ValueKey('filter_chip_category'));
    expect(categoryFilterBtn, findsOneWidget);
    await tester.tap(categoryFilterBtn);
    await tester.pumpAndSettle();

    // Verify Category Filter sheet opened
    expect(find.text('Filter by Category'), findsOneWidget);
    expect(find.text('All Categories'), findsOneWidget);

    // Tap All Categories to dismiss sheet
    await tester.tap(find.text('All Categories'));
    await tester.pumpAndSettle();
    expect(find.text('Filter by Category'), findsNothing);
  });
}

