import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/core/feature_registry/feature_registry.dart';
import 'package:peggy/core/feature_registry/feature_module.dart';
import 'package:peggy/presentation/screens/feature_center_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  group('FeatureRegistry Core Unit Tests', () {
    test('money_management Core module is registered and permanently active', () async {
      final registry = FeatureRegistry();
      await registry.initialize();

      expect(registry.isModuleAvailable('money_management'), isTrue);
      expect(registry.isModuleEnabled('money_management'), isTrue);
      expect(registry.isModuleActive('money_management'), isTrue);

      // Attempt to disable core module must fail
      final result = await registry.setModuleEnabled('money_management', false);
      expect(result, isFalse);
      expect(registry.isModuleActive('money_management'), isTrue);
    });

    test('optional modules default to disabled for fresh installs', () async {
      SharedPreferences.setMockInitialValues({});
      final registry = FeatureRegistry();
      await registry.initialize();

      expect(registry.isModuleEnabled('financial_news'), isFalse);
      expect(registry.isModuleEnabled('financial_intelligence'), isFalse);
      expect(registry.isModuleEnabled('financial_learning'), isFalse);
      expect(registry.isModuleEnabled('aquascape'), isFalse);

      expect(registry.isModuleActive('financial_news'), isFalse);
    });

    test('enabling optional module activates it and notifies listeners', () async {
      final registry = FeatureRegistry();
      await registry.initialize();

      bool notified = false;
      registry.addListener(() {
        notified = true;
      });

      final success = await registry.setModuleEnabled('financial_news', true);
      expect(success, isTrue);
      expect(registry.isModuleEnabled('financial_news'), isTrue);
      expect(registry.isModuleActive('financial_news'), isTrue);
      expect(notified, isTrue);

      // Disable it again
      final disableSuccess = await registry.setModuleEnabled('financial_news', false);
      expect(disableSuccess, isTrue);
      expect(registry.isModuleActive('financial_news'), isFalse);
    });

    test('cannot enable module when marked unavailable by admin policy', () async {
      final registry = FeatureRegistry();
      await registry.initialize();

      await registry.setModuleAvailability('aquascape', false);
      expect(registry.isModuleAvailable('aquascape'), isFalse);

      final success = await registry.setModuleEnabled('aquascape', true);
      expect(success, isFalse);
      expect(registry.isModuleActive('aquascape'), isFalse);

      // Restore availability
      await registry.setModuleAvailability('aquascape', true);
      expect(registry.isModuleAvailable('aquascape'), isTrue);
    });

    test('buildDynamicRoutes generates mapped route table', () {
      final registry = FeatureRegistry();
      final routes = registry.buildDynamicRoutes();

      expect(routes.containsKey('/pockets'), isTrue);
      expect(routes.containsKey('/news'), isTrue);
      expect(routes.containsKey('/currency-exchange'), isTrue);
      expect(routes.containsKey('/education'), isTrue);
      expect(routes.containsKey('/aquascape'), isTrue);
    });
  });

  group('FeatureCenterScreen Widget Tests', () {
    testWidgets('mounts, shows metric cards, and displays module list', (tester) async {
      tester.view.physicalSize = const Size(1200, 3000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final registry = FeatureRegistry();
      await registry.initialize();

      await tester.pumpWidget(
        MaterialApp(
          home: const FeatureCenterScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Assert title and hero card
      expect(find.text('Feature Center'), findsOneWidget);
      expect(find.text('MODULAR ARCHITECTURE'), findsOneWidget);
      expect(find.text('Customize Your Peggy Experience'), findsOneWidget);

      // Assert core module pill and name
      expect(find.text('Money Management Core'), findsOneWidget);
      expect(find.text('CORE'), findsOneWidget);

      // Assert optional modules
      expect(find.text('Financial News & Macro Pulse'), findsOneWidget);
      expect(find.text('Financial Intelligence & FX'), findsOneWidget);
      expect(find.text('Financial Learning & Encyclopedia'), findsOneWidget);
      expect(find.text('Virtual Aquascape Simulation'), findsOneWidget);

      // Assert switches are present for optional modules
      expect(find.byType(Switch), findsWidgets);
    });

    testWidgets('toggling switch updates module activation state', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final registry = FeatureRegistry();
      await registry.initialize();

      await tester.pumpWidget(
        MaterialApp(
          home: const FeatureCenterScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(registry.isModuleActive('financial_news'), isFalse);

      // Find switch for financial news and toggle it
      final switches = find.byType(Switch);
      expect(switches, findsWidgets);

      await tester.tap(switches.first);
      await tester.pumpAndSettle();

      // Assert that at least one optional module was toggled
      final anyActive = registry.getActiveModules().any((m) => !m.isCore);
      expect(anyActive, isTrue);
    });
  });
}
