import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/core/services/timezone_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('TimezoneService Tests', () {
    test('Defaults to auto timezone and detects device timezone', () async {
      final service = TimezoneService();
      final isAuto = await service.isAutoTimezone();
      expect(isAuto, isTrue);

      final tz = await service.getTimezone();
      expect(tz, isNotEmpty);
    });

    test('Can save and retrieve custom timezone', () async {
      final service = TimezoneService();
      await service.setTimezone('Europe/London', isAuto: false);

      final isAuto = await service.isAutoTimezone();
      expect(isAuto, isFalse);

      final tz = await service.getTimezone();
      expect(tz, 'Europe/London');
    });

    test('Supported timezones list includes major Indonesian and global zones', () {
      final list = TimezoneService.supportedTimezones;
      expect(list.any((t) => t['id'] == 'Asia/Jakarta'), isTrue);
      expect(list.any((t) => t['id'] == 'Asia/Makassar'), isTrue);
      expect(list.any((t) => t['id'] == 'Asia/Jayapura'), isTrue);
      expect(list.any((t) => t['id'] == 'UTC'), isTrue);
      expect(list.any((t) => t['id'] == 'America/New_York'), isTrue);
    });

    test('parseToLocal parses ISO string and converts to local', () {
      final service = TimezoneService();
      // UTC time string ending with Z
      final dt = service.parseToLocal('2026-10-24T13:58:35Z');
      expect(dt.isUtc, isFalse); // toLocal converts isUtc to false
    });

    test('formatUtc formats to standard ISO string in UTC', () {
      final service = TimezoneService();
      final dt = DateTime(2026, 10, 24, 20, 58, 35);
      final formatted = service.formatUtc(dt);
      expect(formatted.endsWith('Z'), isTrue);
    });
  });
}
