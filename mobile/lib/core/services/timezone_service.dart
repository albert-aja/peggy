import 'package:shared_preferences/shared_preferences.dart';

/// Service managing user timezone configuration, device timezone detection,
/// and timezone-safe date transformations across the Peggy client application.
class TimezoneService {
  static final TimezoneService _instance = TimezoneService._internal();
  factory TimezoneService() => _instance;
  TimezoneService._internal();

  static const String _prefKeyTimezone = 'peggy_user_timezone';
  static const String _prefKeyIsAuto = 'peggy_timezone_auto';

  static const List<Map<String, String>> supportedTimezones = [
    {
      'id': 'Asia/Jakarta',
      'label': 'WIB - Jakarta, Surabaya (UTC+7)',
      'region': 'Indonesia',
      'offset': '+07:00',
    },
    {
      'id': 'Asia/Makassar',
      'label': 'WITA - Bali, Makassar (UTC+8)',
      'region': 'Indonesia',
      'offset': '+08:00',
    },
    {
      'id': 'Asia/Jayapura',
      'label': 'WIT - Jayapura, Ambon (UTC+9)',
      'region': 'Indonesia',
      'offset': '+09:00',
    },
    {
      'id': 'Asia/Singapore',
      'label': 'SGT - Singapore, Kuala Lumpur (UTC+8)',
      'region': 'Southeast Asia',
      'offset': '+08:00',
    },
    {
      'id': 'Asia/Bangkok',
      'label': 'ICT - Bangkok, Hanoi (UTC+7)',
      'region': 'Southeast Asia',
      'offset': '+07:00',
    },
    {
      'id': 'Asia/Tokyo',
      'label': 'JST - Tokyo, Seoul (UTC+9)',
      'region': 'East Asia',
      'offset': '+09:00',
    },
    {
      'id': 'UTC',
      'label': 'UTC - Universal Coordinated Time (+0)',
      'region': 'Global',
      'offset': '+00:00',
    },
    {
      'id': 'Europe/London',
      'label': 'GMT/BST - London (UTC+0/+1)',
      'region': 'Europe',
      'offset': '+00:00',
    },
    {
      'id': 'Europe/Paris',
      'label': 'CET - Paris, Berlin, Rome (UTC+1/+2)',
      'region': 'Europe',
      'offset': '+01:00',
    },
    {
      'id': 'America/New_York',
      'label': 'ET - New York, Toronto (UTC-5/-4)',
      'region': 'Americas',
      'offset': '-05:00',
    },
    {
      'id': 'America/Chicago',
      'label': 'CT - Chicago, Dallas (UTC-6/-5)',
      'region': 'Americas',
      'offset': '-06:00',
    },
    {
      'id': 'America/Los_Angeles',
      'label': 'PT - Los Angeles, Seattle (UTC-8/-7)',
      'region': 'Americas',
      'offset': '-08:00',
    },
    {
      'id': 'Australia/Sydney',
      'label': 'AEST - Sydney, Melbourne (UTC+10/+11)',
      'region': 'Oceania',
      'offset': '+10:00',
    },
  ];

  /// Resolves the effective timezone ID for this device / user.
  Future<String> getTimezone() async {
    final prefs = await SharedPreferences.getInstance();
    final isAuto = prefs.getBool(_prefKeyIsAuto) ?? true;
    if (!isAuto) {
      final custom = prefs.getString(_prefKeyTimezone);
      if (custom != null && custom.isNotEmpty) {
        return custom;
      }
    }
    return detectDeviceTimezone();
  }

  /// Detects the device's native timezone offset and maps to canonical IANA timezone.
  String detectDeviceTimezone() {
    final now = DateTime.now();
    final offset = now.timeZoneOffset;
    final totalMinutes = offset.inMinutes;

    if (totalMinutes == 420) return 'Asia/Jakarta'; // UTC+7
    if (totalMinutes == 480) return 'Asia/Makassar'; // UTC+8
    if (totalMinutes == 540) return 'Asia/Jayapura'; // UTC+9
    if (totalMinutes == 0) return 'UTC';

    final sign = totalMinutes >= 0 ? '+' : '-';
    final hours = (totalMinutes.abs() ~/ 60).toString().padLeft(2, '0');
    final mins = (totalMinutes.abs() % 60).toString().padLeft(2, '0');
    return '$sign$hours:$mins';
  }

  Future<bool> isAutoTimezone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefKeyIsAuto) ?? true;
  }

  Future<void> setTimezone(String timezone, {bool isAuto = false}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKeyIsAuto, isAuto);
    await prefs.setString(_prefKeyTimezone, timezone);
  }

  /// Safely parses an ISO-8601 string and ensures it is converted to local timezone.
  DateTime parseToLocal(dynamic raw) {
    if (raw == null) return DateTime.now();
    if (raw is DateTime) return raw.toLocal();
    final str = raw.toString().trim();
    if (str.isEmpty) return DateTime.now();
    try {
      return DateTime.parse(str).toLocal();
    } catch (_) {
      return DateTime.now();
    }
  }

  /// Serializes a DateTime into canonical ISO-8601 UTC string.
  String formatUtc(DateTime dt) {
    return dt.toUtc().toIso8601String();
  }
}
