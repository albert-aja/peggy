import 'dart:convert';
import 'package:intl/intl.dart';

/// Represents a public holiday or official national observance.
/// Complies with Nager.Date API schema (v3) with Indonesian holiday localization
/// ("Tanggal Merah" & "Cuti Bersama").
class PublicHoliday {
  final String id;
  final String date; // ISO 8601 YYYY-MM-DD
  final String localName; // e.g., "Hari Raya Idul Fitri", "Tahun Baru Masehi"
  final String name; // e.g., "Eid al-Fitr", "New Year's Day"
  final String countryCode; // e.g., "ID", "US", "SG"
  final bool fixed;
  final bool globalHoliday;
  final List<String> types;
  final bool isCutiBersama;
  final int year;
  final DateTime createdAt;
  final DateTime updatedAt;

  PublicHoliday({
    String? id,
    required this.date,
    required this.localName,
    required this.name,
    this.countryCode = 'ID',
    this.fixed = false,
    this.globalHoliday = true,
    this.types = const ['Public'],
    this.isCutiBersama = false,
    int? year,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? '${countryCode}_${date}_${name.hashCode.abs()}',
        year = year ?? int.tryParse(date.split('-').first) ?? DateTime.now().year,
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  /// Parsed local DateTime for the holiday date at local midnight.
  DateTime get dateTime {
    try {
      final parts = date.split('-');
      if (parts.length == 3) {
        return DateTime(
          int.parse(parts[0]),
          int.parse(parts[1]),
          int.parse(parts[2]),
        );
      }
      return DateTime.parse(date);
    } catch (_) {
      return DateTime.now();
    }
  }

  /// Day of week (1 = Monday, 7 = Sunday).
  int get weekday => dateTime.weekday;

  /// True if the holiday falls on Saturday or Sunday.
  bool get isWeekend =>
      weekday == DateTime.saturday || weekday == DateTime.sunday;

  /// True if holiday falls on a Friday or Monday, creating a natural 3-day long weekend.
  bool get isLongWeekend =>
      weekday == DateTime.friday ||
      weekday == DateTime.monday ||
      isCutiBersama;

  /// Formatted localized string e.g. "Senin, 17 Agu 2026" or "Mon, Aug 17, 2026".
  String formattedDate({String locale = 'id_ID'}) {
    try {
      return DateFormat('EEEE, d MMM yyyy', locale).format(dateTime);
    } catch (_) {
      return DateFormat('EEEE, d MMM yyyy').format(dateTime);
    }
  }

  /// Short formatted date e.g. "17 Agu".
  String shortDate({String locale = 'id_ID'}) {
    try {
      return DateFormat('d MMM', locale).format(dateTime);
    } catch (_) {
      return DateFormat('d MMM').format(dateTime);
    }
  }

  /// Days from today until this holiday (negative if in the past).
  int get daysUntil {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dateTime.year, dateTime.month, dateTime.day);
    return target.difference(today).inDays;
  }

  /// Serialization from Nager.Date API JSON.
  factory PublicHoliday.fromJson(Map<String, dynamic> json) {
    final dateStr = (json['date'] as String?) ?? '';
    final rawTypes = json['types'];
    List<String> typesList = ['Public'];
    if (rawTypes is List) {
      typesList = rawTypes.map((e) => e.toString()).toList();
    }

    final localName = (json['localName'] as String?) ?? '';
    final name = (json['name'] as String?) ?? localName;
    final isCuti = localName.toLowerCase().contains('cuti bersama') ||
        name.toLowerCase().contains('joint holiday') ||
        name.toLowerCase().contains('collective leave');

    return PublicHoliday(
      id: json['id'] as String?,
      date: dateStr,
      localName: localName,
      name: name,
      countryCode: (json['countryCode'] as String?) ?? 'ID',
      fixed: (json['fixed'] as bool?) ?? false,
      globalHoliday: (json['global'] as bool?) ?? true,
      types: typesList,
      isCutiBersama: isCuti,
      year: int.tryParse(dateStr.split('-').first),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'localName': localName,
        'name': name,
        'countryCode': countryCode,
        'fixed': fixed,
        'global': globalHoliday,
        'types': types,
        'isCutiBersama': isCutiBersama,
        'year': year,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  /// SQLite map serialization.
  Map<String, dynamic> toMap() => {
        'id': id,
        'date': date,
        'local_name': localName,
        'name': name,
        'country_code': countryCode,
        'fixed': fixed ? 1 : 0,
        'global_holiday': globalHoliday ? 1 : 0,
        'types': jsonEncode(types),
        'is_cuti_bersama': isCutiBersama ? 1 : 0,
        'year': year,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory PublicHoliday.fromMap(Map<String, dynamic> map) {
    List<String> parsedTypes = ['Public'];
    if (map['types'] != null) {
      try {
        final decoded = jsonDecode(map['types'].toString());
        if (decoded is List) {
          parsedTypes = decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {}
    }

    return PublicHoliday(
      id: map['id'] as String,
      date: map['date'] as String,
      localName: (map['local_name'] as String?) ?? '',
      name: (map['name'] as String?) ?? '',
      countryCode: (map['country_code'] as String?) ?? 'ID',
      fixed: (map['fixed'] as int?) == 1,
      globalHoliday: (map['global_holiday'] as int?) == 1,
      types: parsedTypes,
      isCutiBersama: (map['is_cuti_bersama'] as int?) == 1,
      year: (map['year'] as int?) ?? DateTime.now().year,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
      updatedAt: map['updated_at'] != null
          ? DateTime.tryParse(map['updated_at'].toString())
          : null,
    );
  }

  PublicHoliday copyWith({
    String? id,
    String? date,
    String? localName,
    String? name,
    String? countryCode,
    bool? fixed,
    bool? globalHoliday,
    List<String>? types,
    bool? isCutiBersama,
    int? year,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PublicHoliday(
      id: id ?? this.id,
      date: date ?? this.date,
      localName: localName ?? this.localName,
      name: name ?? this.name,
      countryCode: countryCode ?? this.countryCode,
      fixed: fixed ?? this.fixed,
      globalHoliday: globalHoliday ?? this.globalHoliday,
      types: types ?? this.types,
      isCutiBersama: isCutiBersama ?? this.isCutiBersama,
      year: year ?? this.year,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() =>
      'PublicHoliday($date, $localName, isLongWeekend: $isLongWeekend)';
}
