import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:peggy/data/models/dashboard_widget_item.dart';
import 'package:peggy/domain/services/dashboard_customization_service.dart';
import 'package:peggy/presentation/screens/customize_dashboard_screen.dart';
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
    } catch (_) {}
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DashboardCustomizationService().resetToDefault();
  });

  group('DashboardWidgetItem & Type Unit Tests', () {
    test('Default widgets list contains all 8 expected widget types', () {
      final widgets = DashboardWidgetItem.defaultWidgets;
      expect(widgets.length, equals(8));
      expect(widgets.every((w) => w.isEnabled), isTrue);
      expect(widgets.map((w) => w.type).toSet().length, equals(8));
    });

    test('Serialization to/from JSON roundtrip preserves properties', () {
      const original = DashboardWidgetItem(
        id: 'test_widget',
        type: DashboardWidgetType.quickActions,
        title: 'Custom Title',
        subtitle: 'Custom Subtitle',
        isEnabled: false,
        isLocked: true,
      );

      final json = original.toJson();
      final restored = DashboardWidgetItem.fromJson(json);

      expect(restored.id, equals(original.id));
      expect(restored.type, equals(original.type));
      expect(restored.title, equals(original.title));
      expect(restored.subtitle, equals(original.subtitle));
      expect(restored.isEnabled, equals(original.isEnabled));
      expect(restored.isLocked, equals(original.isLocked));
    });

    test('copyWith updates specified fields correctly', () {
      final widget = DashboardWidgetItem.defaultWidgets.first;
      final updated = widget.copyWith(isEnabled: false, title: 'Renamed');

      expect(updated.id, equals(widget.id));
      expect(updated.isEnabled, isFalse);
      expect(updated.title, equals('Renamed'));
    });
  });

  group('DashboardCustomizationService Unit Tests', () {
    test('Initializes with default widgets when no stored preferences', () async {
      final service = DashboardCustomizationService();
      final widgets = await service.loadConfiguration();

      expect(widgets.length, equals(8));
      expect(widgets[0].type, equals(DashboardWidgetType.balanceSummary));
      expect(widgets[1].type, equals(DashboardWidgetType.quickActions));
    });

    test('Reorders widgets and persists order', () async {
      final service = DashboardCustomizationService();
      await service.loadConfiguration();

      // Move index 0 (balanceSummary) to index 2
      await service.reorderWidgets(0, 2);

      final current = service.widgetConfigNotifier.value;
      expect(current[0].type, equals(DashboardWidgetType.quickActions));
      expect(current[1].type, equals(DashboardWidgetType.balanceSummary));

      // Reloading from prefs should preserve this new sequence
      final reloaded = await service.loadConfiguration();
      expect(reloaded[0].type, equals(DashboardWidgetType.quickActions));
      expect(reloaded[1].type, equals(DashboardWidgetType.balanceSummary));
    });

    test('Toggles widget visibility and persists to storage', () async {
      final service = DashboardCustomizationService();
      await service.loadConfiguration();

      // Disable quickActions
      await service.toggleWidgetVisibility('quick_actions', false);

      final current = service.widgetConfigNotifier.value;
      final quickActions = current.firstWhere((w) => w.id == 'quick_actions');
      expect(quickActions.isEnabled, isFalse);

      // Verify persistence
      final reloaded = await service.loadConfiguration();
      final reloadedQuick = reloaded.firstWhere((w) => w.id == 'quick_actions');
      expect(reloadedQuick.isEnabled, isFalse);
    });

    test('Reset to default restores all 8 widgets in original order and enabled', () async {
      final service = DashboardCustomizationService();
      await service.loadConfiguration();

      await service.toggleWidgetVisibility('balance_summary', false);
      await service.reorderWidgets(0, 4);

      await service.resetToDefault();

      final current = service.widgetConfigNotifier.value;
      expect(current.first.type, equals(DashboardWidgetType.balanceSummary));
      expect(current.every((w) => w.isEnabled), isTrue);
    });
  });

  group('CustomizeDashboardScreen Widget Tests', () {
    Widget buildTestScreen() {
      return const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: Locale('en'),
        home: CustomizeDashboardScreen(),
      );
    }

    testWidgets('Renders all 8 widget cards with drag handles and switches', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      expect(find.text('Customize Dashboard'), findsOneWidget);
      expect(find.text('8 of 8 active'), findsOneWidget);
      expect(find.text('Total Balance & Cashflow'), findsOneWidget);
      expect(find.text('Quick Actions Bar'), findsOneWidget);
      expect(find.text('Feature Shortcuts'), findsOneWidget);
      expect(find.byType(Switch), findsNWidgets(8));
    });

    testWidgets('Toggling a switch changes active count and marks changes', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      // Find the first switch and toggle it off
      final firstSwitch = find.byType(Switch).first;
      await tester.tap(firstSwitch);
      await tester.pumpAndSettle();

      expect(find.text('7 of 8 active'), findsOneWidget);
      expect(find.text('Hidden'), findsOneWidget);

      // Tap Apply Changes button
      await tester.tap(find.text('Apply Changes'));
      await tester.pump();
    });

    testWidgets('Reset button shows confirmation dialog', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      // Tap reset icon in AppBar
      final resetIcon = find.byIcon(Icons.restart_alt_rounded);
      expect(resetIcon, findsOneWidget);
      await tester.tap(resetIcon);
      await tester.pumpAndSettle();

      expect(find.text('Reset Dashboard Layout?'), findsOneWidget);
      expect(find.text('Reset'), findsWidgets);

      // Confirm reset
      await tester.tap(find.widgetWithText(FilledButton, 'Reset'));
      await tester.pumpAndSettle();

      expect(find.text('8 of 8 active'), findsOneWidget);
    });
  });

  group('HomeScreen Customizable Dashboard Integration Tests', () {
    Widget buildTestHome() {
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

    testWidgets('HomeScreen displays customize dashboard buttons', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.runAsync(() async {
        await tester.pumpWidget(buildTestHome());
        await Future.delayed(const Duration(milliseconds: 300));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // AppBar customize button exists
      expect(find.byKey(const ValueKey('home_customize_dashboard_button')), findsOneWidget);

      // Footer customize button exists
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('customize_dashboard_footer_button')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const ValueKey('customize_dashboard_footer_button')), findsOneWidget);
      expect(find.text('Customize Dashboard'), findsWidgets);
    });

    testWidgets('Disabling a widget in service dynamically removes it from dashboard', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.runAsync(() async {
        await tester.pumpWidget(buildTestHome());
        await Future.delayed(const Duration(milliseconds: 300));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Initially Quick Actions is visible
      expect(find.text('Quick Actions'), findsOneWidget);

      // Disable quick_actions via customization service
      final service = DashboardCustomizationService();
      await service.toggleWidgetVisibility('quick_actions', false);
      await tester.pumpAndSettle();

      // Quick Actions should now be hidden from HomeScreen
      expect(find.text('Quick Actions'), findsNothing);

      // Re-enable quick_actions
      await service.toggleWidgetVisibility('quick_actions', true);
      await tester.pumpAndSettle();

      expect(find.text('Quick Actions'), findsOneWidget);
    });
  });
}
