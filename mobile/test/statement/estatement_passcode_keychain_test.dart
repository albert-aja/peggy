import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/pdf_passcode_entry.dart';
import 'package:peggy/domain/services/estatement_passcode_keychain_service.dart';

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

  group('EStatementPasscodeKeychainService Unit Tests', () {
    test('Initial keychain is empty', () async {
      final service = EStatementPasscodeKeychainService();
      final passcodes = await service.getAllPasscodes(forceRefresh: true);
      expect(passcodes, isEmpty);
    });

    test('Saves and retrieves bank PDF passcodes with hardware keystore isolation', () async {
      final service = EStatementPasscodeKeychainService();

      final saved = await service.savePasscode(
        bankId: 'bca',
        bankName: 'Bank Central Asia (BCA)',
        label: 'My BCA DOB Passcode',
        passcode: '24051995',
        formatHint: 'DDMMYYYY',
        isDefault: true,
      );

      expect(saved.id, isNotEmpty);
      expect(saved.bankId, 'bca');
      expect(saved.label, 'My BCA DOB Passcode');
      expect(saved.passcode, '24051995');
      expect(saved.isDefault, isTrue);

      // Verify metadata index and secret separation in secure storage
      expect(mockStorage.containsKey(EStatementPasscodeKeychainService.keyIndex), isTrue);
      expect(mockStorage.containsKey('${EStatementPasscodeKeychainService.secretPrefix}${saved.id}'), isTrue);
      expect(mockStorage['${EStatementPasscodeKeychainService.secretPrefix}${saved.id}'], '24051995');

      final list = await service.getAllPasscodes(forceRefresh: true);
      expect(list.length, equals(1));
      expect(list.first.passcode, '24051995');
      expect(list.first.maskedPasscode, '••/••/••••');
      expect(list.first.formattedDob, '24/05/1995');
    });

    test('Masking helpers format correctly for different formats', () {
      final dobEntry = PdfPasscodeEntry(
        id: '1',
        bankId: 'bca',
        bankName: 'BCA',
        label: 'DOB',
        passcode: '15081992',
        formatHint: 'DDMMYYYY',
        createdAt: DateTime.now(),
      );
      expect(dobEntry.maskedPasscode, '••/••/••••');
      expect(dobEntry.formattedDob, '15/08/1992');

      final shortEntry = PdfPasscodeEntry(
        id: '2',
        bankId: 'mandiri',
        bankName: 'Mandiri',
        label: 'Short',
        passcode: '150892',
        formatHint: 'DDMMYY',
        createdAt: DateTime.now(),
      );
      expect(shortEntry.maskedPasscode, '••/••/••');

      final customEntry = PdfPasscodeEntry(
        id: '3',
        bankId: 'custom',
        bankName: 'Custom',
        label: 'Custom Pass',
        passcode: 'Secret123',
        formatHint: 'CUSTOM',
        createdAt: DateTime.now(),
      );
      expect(customEntry.maskedPasscode, '•••••••••');
    });

    test('Updates existing passcode and promotes default', () async {
      final service = EStatementPasscodeKeychainService();

      final e1 = await service.savePasscode(
        bankId: 'bca',
        bankName: 'BCA',
        label: 'BCA Passcode',
        passcode: '24051995',
        isDefault: true,
      );

      final e2 = await service.savePasscode(
        bankId: 'mandiri',
        bankName: 'Mandiri',
        label: 'Mandiri Passcode',
        passcode: '15081992',
        isDefault: false,
      );

      // Make Mandiri the default
      await service.setDefault(e2.id);

      final list = await service.getAllPasscodes(forceRefresh: true);
      expect(list.first.id, equals(e2.id));
      expect(list.first.isDefault, isTrue);

      final bcaItem = list.firstWhere((e) => e.id == e1.id);
      expect(bcaItem.isDefault, isFalse);

      // Update secret
      await service.updatePasscode(bcaItem, newPasscode: '01011990');
      final updatedSecret = await service.getPasscodeSecret(e1.id);
      expect(updatedSecret, '01011990');
    });

    test('getMatchingPasscodesForBank prioritizes exact bank match, then default, then others', () async {
      final service = EStatementPasscodeKeychainService();

      await service.savePasscode(
        bankId: 'bri',
        bankName: 'BRI',
        label: 'BRI Default Pass',
        passcode: '01011990',
        isDefault: true,
      );

      final mandiri = await service.savePasscode(
        bankId: 'mandiri',
        bankName: 'Bank Mandiri',
        label: 'Mandiri Pass',
        passcode: '15081992',
        isDefault: false,
      );

      await service.savePasscode(
        bankId: 'bca',
        bankName: 'Bank Central Asia',
        label: 'BCA Pass',
        passcode: '24051995',
        isDefault: false,
      );

      // Search for 'Mandiri'
      final matches = await service.getMatchingPasscodesForBank('Livin Mandiri');
      expect(matches.isNotEmpty, isTrue);
      // Mandiri should be first even though BRI is default
      expect(matches.first.id, equals(mandiri.id));
      // BRI (default) should be second
      expect(matches[1].bankId, 'bri');
    });

    test('recordUse increments useCount and updates lastUsedAt timestamp', () async {
      final service = EStatementPasscodeKeychainService();

      final entry = await service.savePasscode(
        bankId: 'bca',
        bankName: 'BCA',
        label: 'BCA DOB',
        passcode: '24051995',
      );

      expect(entry.useCount, 0);
      expect(entry.lastUsedAt, isNull);

      await service.recordUse(entry.id);

      final updated = await service.getPasscode(entry.id);
      expect(updated!.useCount, 1);
      expect(updated.lastUsedAt, isNotNull);
    });

    test('Deletes passcode entry and clears secret from secure storage', () async {
      final service = EStatementPasscodeKeychainService();

      final entry = await service.savePasscode(
        bankId: 'bca',
        bankName: 'BCA',
        label: 'BCA DOB',
        passcode: '24051995',
      );

      expect(mockStorage.containsKey('${EStatementPasscodeKeychainService.secretPrefix}${entry.id}'), isTrue);

      await service.deletePasscode(entry.id);

      expect(mockStorage.containsKey('${EStatementPasscodeKeychainService.secretPrefix}${entry.id}'), isFalse);
      final list = await service.getAllPasscodes(forceRefresh: true);
      expect(list, isEmpty);
    });

    test('DOB validation and parser tests', () {
      expect(EStatementPasscodeKeychainService.isValidDob('24051995'), isTrue);
      expect(EStatementPasscodeKeychainService.isValidDob('24/05/1995'), isTrue);
      expect(EStatementPasscodeKeychainService.isValidDob('31122000'), isTrue);

      // Invalid dates
      expect(EStatementPasscodeKeychainService.isValidDob('32011995'), isFalse); // invalid day
      expect(EStatementPasscodeKeychainService.isValidDob('24131995'), isFalse); // invalid month
      expect(EStatementPasscodeKeychainService.isValidDob('2405'), isFalse); // too short
      expect(EStatementPasscodeKeychainService.isValidDob('abcdefgh'), isFalse); // non-numeric
      expect(EStatementPasscodeKeychainService.isValidDob('31021995'), isFalse); // Feb 31 does not exist

      final parsed = EStatementPasscodeKeychainService.parseDob('24051995');
      expect(parsed, isNotNull);
      expect(parsed!.day, 24);
      expect(parsed.month, 5);
      expect(parsed.year, 1995);

      final formatted = EStatementPasscodeKeychainService.formatAsDob(DateTime(1995, 5, 24));
      expect(formatted, '24051995');
    });
  });
}
