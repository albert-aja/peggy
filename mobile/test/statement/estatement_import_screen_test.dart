import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_pocket_repository.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/domain/services/estatement_passcode_keychain_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/presentation/screens/estatement_import_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  final Map<String, String> mockStorage = {};

  setUpAll(() {
    const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (MethodCall methodCall) async {
        final Map<dynamic, dynamic>? args = methodCall.arguments as Map<dynamic, dynamic>?;
        final String? key = args?['key'] as String?;

        switch (methodCall.method) {
          case 'read':
            return mockStorage[key];
          case 'write':
            final String? value = args?['value'] as String?;
            if (key != null && value != null) {
              mockStorage[key] = value;
            }
            return null;
          case 'delete':
            if (key != null) {
              mockStorage.remove(key);
            }
            return null;
          case 'deleteAll':
            mockStorage.clear();
            return null;
          case 'readAll':
            return Map<String, String>.from(mockStorage);
          case 'containsKey':
            return mockStorage.containsKey(key);
          default:
            return null;
        }
      },
    );
  });

  late AppDatabase appDatabase;
  late Pocket testPocket;

  setUp(() async {
    mockStorage.clear();
    EStatementPasscodeKeychainService().clearMemoryCache();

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
    testWidgets('Renders importer screen with 3 input tabs and Keychain icon in AppBar', (WidgetTester tester) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      expect(find.text('E-Statement / Mutasi Importer'), findsOneWidget);
      expect(find.byIcon(Icons.key_rounded), findsOneWidget);
      expect(find.text('Upload File'), findsOneWidget);
      expect(find.text('Paste Text'), findsOneWidget);
      expect(find.text('Demo Samples'), findsOneWidget);
      expect(find.text('Choose Bank Statement File'), findsOneWidget);
      expect(find.textContaining('Password-protected PDFs auto-unlock via Encrypted Keychain'), findsOneWidget);
    });

    testWidgets('Loads Demo Sample and renders parsed transactions with deduplication status', (WidgetTester tester) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      // Tap on 'Demo Samples' tab
      await tester.tap(find.text('Demo Samples'));
      await tester.pumpAndSettle();

      expect(find.text('Encrypted BCA E-Statement (PDF)'), findsOneWidget);
      expect(find.text('LOCKED PDF'), findsOneWidget);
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

    testWidgets('Tapping Encrypted PDF demo sample opens 1-Tap Auto-Unlock modal and unlocks with saved passcode', (WidgetTester tester) async {
      // Pre-save BCA passcode into keychain
      final keychain = EStatementPasscodeKeychainService();
      await keychain.savePasscode(
        bankId: 'bca',
        bankName: 'Bank Central Asia (BCA)',
        label: 'My BCA DOB Passcode',
        passcode: '24051995',
        formatHint: 'DDMMYYYY',
        isDefault: true,
      );

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      // Tap on Demo Samples tab
      await tester.tap(find.text('Demo Samples'));
      await tester.pumpAndSettle();

      // Tap Unlock on the Encrypted BCA PDF sample
      final unlockBtn = find.widgetWithText(ElevatedButton, 'Unlock');
      expect(unlockBtn, findsOneWidget);
      await tester.tap(unlockBtn);
      await tester.pumpAndSettle();

      // 1-Tap Unlock Bottom Sheet should appear
      expect(find.text('Encrypted E-Statement PDF'), findsOneWidget);
      expect(find.textContaining('1-Tap Unlock with BCA'), findsOneWidget);

      // Tap the prominent 1-Tap Unlock button
      final oneTapButton = find.textContaining('1-Tap Unlock with BCA');
      await tester.tap(oneTapButton);
      await tester.pumpAndSettle();

      // Should have successfully decrypted and parsed transactions into the review screen!
      expect(find.text('BCA'), findsWidgets);
      expect(find.textContaining('transactions'), findsWidgets);
      expect(find.text('Total Inflow (CR)'), findsOneWidget);
      expect(find.text('Total Outflow (DB)'), findsOneWidget);
    });
  });
}
