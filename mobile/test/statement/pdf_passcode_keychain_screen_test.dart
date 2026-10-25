import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/domain/services/estatement_passcode_keychain_service.dart';
import 'package:peggy/presentation/screens/pdf_passcode_keychain_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

  setUp(() {
    mockStorage.clear();
    EStatementPasscodeKeychainService().clearMemoryCache();
  });

  Widget createWidgetUnderTest() {
    return const MaterialApp(
      home: PdfPasscodeKeychainScreen(),
    );
  }

  group('PdfPasscodeKeychainScreen Widget Tests', () {
    testWidgets('Renders empty state when no passcodes saved', (WidgetTester tester) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      expect(find.text('PDF Passcode Keychain'), findsOneWidget);
      expect(find.text('1-Tap E-Statement Auto-Unlock'), findsOneWidget);
      expect(find.text('Hardware Keystore & Secure Enclave Protection'), findsOneWidget);
      expect(find.text('No Bank Passcodes Saved Yet'), findsOneWidget);
      expect(find.text('Add My First Bank Passcode'), findsOneWidget);
    });

    testWidgets('Renders saved bank passcode card with masked digits and test button', (WidgetTester tester) async {
      final service = EStatementPasscodeKeychainService();
      await service.savePasscode(
        bankId: 'bca',
        bankName: 'Bank Central Asia (BCA)',
        label: 'My BCA DOB Passcode',
        passcode: '24051995',
        formatHint: 'DDMMYYYY',
        isDefault: true,
      );

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      expect(find.text('SAVED BANK PASSCODES (1)'), findsOneWidget);
      expect(find.text('My BCA DOB Passcode'), findsOneWidget);
      expect(find.text('Bank Central Asia (BCA)'), findsOneWidget);
      expect(find.text('••/••/••••'), findsOneWidget);
      expect(find.text('DEFAULT'), findsOneWidget);

      // Verify Test button is present
      expect(find.text('Test'), findsOneWidget);
    });

    testWidgets('Tapping reveal icon reveals decrypted passcode', (WidgetTester tester) async {
      final service = EStatementPasscodeKeychainService();
      await service.savePasscode(
        bankId: 'mandiri',
        bankName: 'Bank Mandiri (Livin\')',
        label: 'Mandiri Livin Passcode',
        passcode: '15081992',
        formatHint: 'DDMMYYYY',
        isDefault: true,
      );

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      expect(find.text('••/••/••••'), findsOneWidget);
      expect(find.text('15081992'), findsNothing);

      // Tap reveal eye button
      final eyeButton = find.byIcon(Icons.visibility);
      expect(eyeButton, findsOneWidget);
      await tester.tap(eyeButton);
      await tester.pumpAndSettle();

      // Now revealed
      expect(find.text('15081992'), findsOneWidget);
      expect(find.text('DOB: 15/08/1992'), findsOneWidget);
    });

    testWidgets('Opens Add Bank Passcode modal sheet when tapping add button', (WidgetTester tester) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      final addBtn = find.text('Add My First Bank Passcode');
      await tester.tap(addBtn);
      await tester.pumpAndSettle();

      expect(find.text('Add Bank PDF Passcode'), findsOneWidget);
      expect(find.text('Select Bank'), findsOneWidget);
      expect(find.text('Passcode (Date of Birth)'), findsOneWidget);
      expect(find.text('Pick Date'), findsOneWidget);
      expect(find.text('Save to Secure Keychain'), findsOneWidget);
    });
  });
}
