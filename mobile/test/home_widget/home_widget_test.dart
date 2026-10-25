import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/home_widget_snapshot.dart';
import 'package:peggy/domain/services/home_widget_service.dart';
import 'package:peggy/presentation/screens/home_screen_widget_hub_screen.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await AppDatabase().initInMemory();
  });

  tearDownAll(() async {
    await AppDatabase().close();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    HomeWidgetService().configNotifier.value = const HomeWidgetConfiguration();
    HomeWidgetService().snapshotNotifier.value = null;
  });

  group('HomeWidgetSnapshot Model Tests', () {
    test('JSON serialization and deserialization roundtrip', () {
      final now = DateTime.now();
      final original = HomeWidgetSnapshot(
        totalBalance: 15500000.0,
        formattedBalance: 'Rp 15.500.000',
        currencyCode: 'IDR',
        safeToSpend: 6200000.0,
        formattedSafeToSpend: 'Rp 6.200.000',
        todayExpense: 175000.0,
        formattedTodayExpense: 'Rp 175.000',
        monthlyExpense: 4200000.0,
        formattedMonthlyExpense: 'Rp 4.200.000',
        pocketCount: 3,
        primaryPocketName: 'Main BCA Account',
        isPrivacyMasked: false,
        lastUpdated: now,
        actions: WidgetQuickAction.defaultActions,
      );

      final json = original.toJson();
      final deserialized = HomeWidgetSnapshot.fromJson(json);

      expect(deserialized.totalBalance, 15500000.0);
      expect(deserialized.formattedBalance, 'Rp 15.500.000');
      expect(deserialized.currencyCode, 'IDR');
      expect(deserialized.safeToSpend, 6200000.0);
      expect(deserialized.pocketCount, 3);
      expect(deserialized.primaryPocketName, 'Main BCA Account');
      expect(deserialized.isPrivacyMasked, isFalse);
      expect(deserialized.actions.length, WidgetQuickAction.defaultActions.length);
    });

    test('Privacy mode balance masking logic', () {
      final snapshotUnmasked = HomeWidgetSnapshot.mock(isMasked: false);
      expect(snapshotUnmasked.displayBalance, 'Rp 10.350.000');
      expect(snapshotUnmasked.displaySafeToSpend, 'Rp 4.200.000');

      final snapshotMasked = HomeWidgetSnapshot.mock(isMasked: true);
      expect(snapshotMasked.displayBalance, 'Rp ••••••••');
      expect(snapshotMasked.displaySafeToSpend, 'Rp ••••••');
    });

    test('Default quick action shortcuts point to valid peggy:// URIs', () {
      final actions = WidgetQuickAction.defaultActions;
      expect(actions.isNotEmpty, isTrue);

      final expenseAction = actions.firstWhere((a) => a.type == WidgetQuickActionType.expense);
      expect(expenseAction.deepLinkUri, 'peggy://transaction/new?type=expense');

      final incomeAction = actions.firstWhere((a) => a.type == WidgetQuickActionType.income);
      expect(incomeAction.deepLinkUri, 'peggy://transaction/new?type=income');

      final qrisAction = actions.firstWhere((a) => a.type == WidgetQuickActionType.qris);
      expect(qrisAction.deepLinkUri, 'peggy://pay');
    });

    test('Relative last updated human-readable formatting', () {
      final justNow = DateTime.now();
      final snapshot = HomeWidgetSnapshot.mock().copyWith(lastUpdated: justNow);
      expect(snapshot.relativeLastUpdated, 'Just now');

      final fiveMinAgo = DateTime.now().subtract(const Duration(minutes: 5));
      final snapshot5m = HomeWidgetSnapshot.mock().copyWith(lastUpdated: fiveMinAgo);
      expect(snapshot5m.relativeLastUpdated, '5m ago');
    });
  });

  group('HomeWidgetConfiguration Model Tests', () {
    test('Configuration JSON serialization and copyWith', () {
      const config = HomeWidgetConfiguration(
        pocketFilterId: 'pocket-123',
        pocketFilterName: 'Mandiri Savings',
        isPrivacyMaskDefault: true,
        themeStyle: WidgetThemeStyle.obsidianBlack,
        showSafeToSpend: false,
        showTodayExpense: true,
        layoutSize: WidgetLayoutSize.small2x1,
      );

      final json = config.toJson();
      final parsed = HomeWidgetConfiguration.fromJson(json);

      expect(parsed.pocketFilterId, 'pocket-123');
      expect(parsed.pocketFilterName, 'Mandiri Savings');
      expect(parsed.isPrivacyMaskDefault, isTrue);
      expect(parsed.themeStyle, WidgetThemeStyle.obsidianBlack);
      expect(parsed.showSafeToSpend, isFalse);
      expect(parsed.layoutSize, WidgetLayoutSize.small2x1);

      final updated = parsed.copyWith(
        themeStyle: WidgetThemeStyle.royalAmethyst,
        showSafeToSpend: true,
      );
      expect(updated.themeStyle, WidgetThemeStyle.royalAmethyst);
      expect(updated.showSafeToSpend, isTrue);
      expect(updated.pocketFilterId, 'pocket-123');
    });

    test('Theme styles have distinct valid hex colors', () {
      for (final style in WidgetThemeStyle.values) {
        expect(style.displayName.isNotEmpty, isTrue);
        expect(style.backgroundGradientStart, isNonZero);
        expect(style.backgroundGradientEnd, isNonZero);
        expect(style.accentColor, isNonZero);
      }
    });
  });

  group('HomeWidgetService Unit Tests', () {
    late HomeWidgetService service;

    setUp(() {
      service = HomeWidgetService();
    });

    test('Currency formatting handles IDR without decimals and standard format', () {
      final formattedIdr = service.formatCurrency(12500000, currency: 'IDR');
      expect(formattedIdr, contains('12.500.000'));

      final formattedUsd = service.formatCurrency(150.50, currency: 'USD');
      expect(formattedUsd, contains('150.50'));
    });

    test('Snapshot computation produces populated HomeWidgetSnapshot', () async {
      await service.initialize();
      final snapshot = await service.computeSnapshot();

      expect(snapshot, isNotNull);
      expect(snapshot.formattedBalance.isNotEmpty, isTrue);
      expect(snapshot.currencyCode, isNotEmpty);
      expect(snapshot.actions.length, greaterThanOrEqualTo(3));
    });

    test('Toggling privacy mask flips the mask state and broadcasts update', () async {
      await service.initialize();
      final initialMask = service.snapshotNotifier.value?.isPrivacyMasked ?? false;
      final newMask = await service.togglePrivacyMask();

      expect(newMask, !initialMask);
      expect(service.snapshotNotifier.value?.isPrivacyMasked, newMask);

      // Toggle back
      final reversed = await service.togglePrivacyMask();
      expect(reversed, initialMask);
    });

    test('Save configuration persists new settings in service state', () async {
      await service.initialize();
      const testConfig = HomeWidgetConfiguration(
        pocketFilterName: 'Test Pocket',
        isPrivacyMaskDefault: true,
        themeStyle: WidgetThemeStyle.midnightNavy,
        layoutSize: WidgetLayoutSize.bar4x1,
      );

      await service.saveConfiguration(testConfig);
      expect(service.configNotifier.value.pocketFilterName, 'Test Pocket');
      expect(service.configNotifier.value.themeStyle, WidgetThemeStyle.midnightNavy);
      expect(service.configNotifier.value.layoutSize, WidgetLayoutSize.bar4x1);
    });
  });

  group('HomeScreenWidgetHubScreen Widget Tests', () {
    testWidgets('Renders Home Screen Widgets Hub with Hero, Format Selector and Tabs',
        (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          home: HomeScreenWidgetHubScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Screen Title and Hero Section
      expect(find.text('Home Screen Widgets'), findsOneWidget);
      expect(find.text('P4 — Home Screen Widgets'), findsOneWidget);
      expect(find.text('Glanceable balance, safe-to-spend & 1-tap shortcuts'), findsOneWidget);

      // Verify Layout Format Selector buttons
      expect(find.text('Card (4x2)'), findsOneWidget);
      expect(find.text('Compact (2x1)'), findsOneWidget);
      expect(find.text('Bar (4x1)'), findsOneWidget);

      // Verify Phone Simulator launcher items
      expect(find.text('09:41'), findsOneWidget);
      expect(find.text('Phone'), findsOneWidget);
      expect(find.text('Messages'), findsOneWidget);

      // Verify Action Buttons on Medium Widget
      expect(find.text('+ Expense'), findsWidgets);
      expect(find.text('+ Income'), findsWidgets);
      expect(find.text('Scan QR'), findsOneWidget);

      // Verify Customization & Styling Card
      expect(find.text('Widget Preferences & Styling'), findsOneWidget);
      expect(find.text('Mask Balance by Default (Privacy Mode)'), findsOneWidget);

      // Verify Platform Installation Guide Tabs
      expect(find.text('Android (AppWidget)'), findsOneWidget);
      expect(find.text('iOS (WidgetKit)'), findsOneWidget);
    });

    testWidgets('Switching widget format switches live preview layout', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: HomeScreenWidgetHubScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Compact (2x1) layout format button
      await tester.tap(find.text('Compact (2x1)'));
      await tester.pumpAndSettle();

      // Small widget shows "+ Add" button
      expect(find.text('+ Add'), findsOneWidget);

      // Tap Bar (4x1) layout format button
      await tester.tap(find.text('Bar (4x1)'));
      await tester.pumpAndSettle();

      // Bar widget shows "Peggy Quick-Bar"
      expect(find.text('Peggy Quick-Bar'), findsOneWidget);
    });

    testWidgets('Tapping privacy mask toggles display balance between value and dots',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: HomeScreenWidgetHubScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Initially unmasked: primary balance display does not equal masked
      final maskedBalanceFinder = find.byWidgetPredicate(
        (w) => w is Text && w.data == 'Rp ••••••••',
      );
      expect(maskedBalanceFinder, findsNothing);

      // Tap on Mask button
      await tester.tap(find.text('Hide'));
      await tester.pumpAndSettle();

      // Balance is now masked
      expect(maskedBalanceFinder, findsOneWidget);
      expect(find.text('Masked'), findsOneWidget);
    });
  });
}
