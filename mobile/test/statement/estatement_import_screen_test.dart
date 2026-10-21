import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_pocket_repository.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/presentation/screens/estatement_import_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late AppDatabase appDatabase;
  late Pocket testPocket;

  setUp(() async {
    appDatabase = AppDatabase();
    await appDatabase.initInMemory();

    final pocketRepo = LocalPocketRepository(appDatabase: appDatabase);
    final pocketService = PocketService(repository: pocketRepo);

    testPocket = const Pocket(
      id: '2',
      name: 'BCA Account',
      type: PocketType.bank,
      currency: 'IDR',
      balance: 10000000.0,
      institutionId: 'Bank Central Asia (BCA)',
    );

    await pocketService.createPocket(
      name: testPocket.name,
      type: PocketType.bank,
      currency: testPocket.currency,
      initialBalance: testPocket.balance,
      institutionId: testPocket.institutionId,
    );
  });

  Widget createWidgetUnderTest() {
    return MaterialApp(
      home: EStatementImportScreen(initialPocket: testPocket),
    );
  }

  group('EStatementImportScreen Widget Tests', () {
    testWidgets('Renders importer screen with 3 input tabs', (WidgetTester tester) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      expect(find.text('E-Statement / Mutasi Importer'), findsOneWidget);
      expect(find.text('Upload File'), findsOneWidget);
      expect(find.text('Paste Text'), findsOneWidget);
      expect(find.text('Demo Samples'), findsOneWidget);
      expect(find.text('Choose Bank Statement File'), findsOneWidget);
    });

    testWidgets('Loads Demo Sample and renders parsed transactions with deduplication status', (WidgetTester tester) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      // Tap on 'Demo Samples' tab
      await tester.tap(find.text('Demo Samples'));
      await tester.pumpAndSettle();

      expect(find.text('BCA Mutasi (KlikBCA Text)'), findsOneWidget);
      expect(find.text('Bank Mandiri (Livin\' CSV)'), findsOneWidget);
      expect(find.text('Bank BRI (BRImo CSV)'), findsOneWidget);

      // Tap 'Try' on BCA Mutasi
      final tryButtons = find.widgetWithText(ElevatedButton, 'Try');
      expect(tryButtons, findsWidgets);
      await tester.tap(tryButtons.first);
      await tester.pumpAndSettle();

      // Should now display the Parsed Statement Review section
      expect(find.text('BCA'), findsOneWidget);
      expect(find.textContaining('transactions'), findsWidgets);
      expect(find.text('Total Inflow (CR)'), findsOneWidget);
      expect(find.text('Total Outflow (DB)'), findsOneWidget);

      // Verify bottom import button is visible
      expect(find.textContaining('Import'), findsWidgets);
    });
  });
}
