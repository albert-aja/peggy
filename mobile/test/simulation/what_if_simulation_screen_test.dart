import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/what_if_simulation_screen.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(
      envString:
          'API_BASE_URL=http://localhost:8080\nSUPABASE_URL=http://localhost:54321\nSUPABASE_ANON_KEY=mock-key',
    );
  });

  Widget createTestWidget() {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeProvider>.value(value: ThemeProvider()),
      ],
      child: const MaterialApp(
        home: WhatIfSimulationScreen(),
      ),
    );
  }

  group('WhatIfSimulationScreen Widget Tests', () {
    testWidgets('mounts successfully and displays header and preset chips', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('What-If Simulator'), findsOneWidget);
      expect(find.text('Quick-Test Scenarios'), findsOneWidget);
      expect(find.text('Trim Discretionary (-20%)'), findsOneWidget);
      expect(find.text('Projected Monthly Change'), findsOneWidget);
    });

    testWidgets('displays tab bars for Income, Categories, Commitments, Goals/Shocks', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Income'), findsOneWidget);
      expect(find.text('Categories'), findsOneWidget);
      expect(find.text('Commitments'), findsOneWidget);
      expect(find.text('Goals/Shocks'), findsOneWidget);
    });

    testWidgets('tapping a preset scenario updates simulation state', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      final presetFinder = find.text('Trim Discretionary (-20%)');
      expect(presetFinder, findsOneWidget);

      await tester.tap(presetFinder);
      await tester.pumpAndSettle();

      expect(find.text('Simulation Takeaways & Diagnostics'), findsOneWidget);
    });

    testWidgets('switching tabs renders category sliders and commitments', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Switch to Categories tab
      await tester.tap(find.text('Categories'));
      await tester.pumpAndSettle();

      expect(find.text('Category Spending Trims (or Inflation)'), findsOneWidget);

      // Switch to Commitments tab
      await tester.tap(find.text('Commitments'));
      await tester.pumpAndSettle();

      expect(find.text('Added Recurring Commitments'), findsOneWidget);
    });
  });
}
