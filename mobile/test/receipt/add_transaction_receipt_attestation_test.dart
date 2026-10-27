import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/domain/models/receipt_attestation.dart';
import 'package:peggy/domain/services/receipt_attestation_service.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/add_transaction_screen.dart';
import 'package:peggy/presentation/widgets/receipt_attestation_badge.dart';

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
    await AppDatabase().initInMemory();
    SharedPreferences.setMockInitialValues({});
  });

  tearDownAll(() async {
    await AppDatabase().close();
  });

  Widget buildTestScreen() {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeProvider>.value(value: ThemeProvider()),
      ],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: Locale('en'),
        home: AddTransactionScreen(),
      ),
    );
  }

  testWidgets('Attaching Sample Photo triggers cryptographic attestation and renders badge', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    ReceiptAttestationService().setMockCredentials(
      deviceId: 'PEG-DEV-TEST01',
      secretKey: 'mock_secret_key_12345678',
    );

    await tester.pumpWidget(buildTestScreen());
    await tester.pumpAndSettle();

    // Scroll to and verify Sample Photo button exists
    final samplePhotoBtn = find.text('Sample Photo');
    await tester.ensureVisible(samplePhotoBtn);
    expect(samplePhotoBtn, findsOneWidget);

    // Tap Sample Photo
    await tester.tap(samplePhotoBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Allow background async attestation and DB write to complete
    await tester.runAsync(() async {
      await Future.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();

    // Verify filename is shown
    expect(find.textContaining('receipt_'), findsOneWidget);

    // Verify ReceiptAttestationBadge is visible
    expect(find.byType(ReceiptAttestationBadge), findsOneWidget);
    expect(find.textContaining('SHA-256:'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(
          const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();
    }
  });
}
