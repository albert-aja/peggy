import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/indonesian_holidays_fallback.dart';
import 'package:peggy/data/datasources/local/local_holiday_repository.dart';
import 'package:peggy/data/models/holiday_intelligence_models.dart';
import 'package:peggy/data/models/public_holiday.dart';
import 'package:peggy/domain/services/holiday_service.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('IndonesianHolidaysFallback Tests', () {
    test('contains comprehensive official holidays for 2026', () {
      final holidays = IndonesianHolidaysFallback.getHolidaysForYear(2026);
      expect(holidays.isNotEmpty, true);

      final dates = holidays.map((h) => h.date).toSet();
      expect(dates.contains('2026-01-01'), true); // New Year
      expect(dates.contains('2026-03-21'), true); // Eid al-Fitr Day 1
      expect(dates.contains('2026-03-23'), true); // Cuti Bersama
      expect(dates.contains('2026-05-01'), true); // Labour Day
      expect(dates.contains('2026-06-01'), true); // Pancasila Day
      expect(dates.contains('2026-08-17'), true); // Independence Day
      expect(dates.contains('2026-12-25'), true); // Christmas Day

      // Check Cuti Bersama presence
      final cutiList = holidays.where((h) => h.isCutiBersama).toList();
      expect(cutiList.isNotEmpty, true);
    });

    test('fallback returns valid list for 2024, 2025, 2027', () {
      expect(IndonesianHolidaysFallback.getHolidaysForYear(2024).isNotEmpty, true);
      expect(IndonesianHolidaysFallback.getHolidaysForYear(2025).isNotEmpty, true);
      expect(IndonesianHolidaysFallback.getHolidaysForYear(2027).isNotEmpty, true);
    });
  });

  group('LocalHolidayRepository Tests', () {
    late AppDatabase appDb;
    late LocalHolidayRepository repository;

    setUp(() async {
      appDb = AppDatabase();
      await appDb.initInMemory();
      repository = LocalHolidayRepository(appDb: appDb);
    });

    tearDown(() async {
      await appDb.close();
    });

    test('saves and retrieves holidays by country and year', () async {
      final sample = [
        PublicHoliday(
          date: '2026-01-01',
          localName: 'Tahun Baru 2026',
          name: "New Year's Day",
          countryCode: 'ID',
        ),
        PublicHoliday(
          date: '2026-08-17',
          localName: 'HUT RI Ke-81',
          name: 'Independence Day',
          countryCode: 'ID',
        ),
      ];

      await repository.saveHolidays(sample);

      final fetched = await repository.getHolidays('ID', 2026);
      expect(fetched.length, 2);
      expect(fetched[0].date, '2026-01-01');
      expect(fetched[1].date, '2026-08-17');
    });

    test('queries holidays for a specific month', () async {
      final sample = [
        PublicHoliday(date: '2026-05-01', localName: 'Hari Buruh', name: 'Labour Day'),
        PublicHoliday(date: '2026-05-14', localName: 'Kenaikan Isa Almasih', name: 'Ascension'),
        PublicHoliday(date: '2026-06-01', localName: 'Hari Pancasila', name: 'Pancasila Day'),
      ];

      await repository.saveHolidays(sample);

      final mayHolidays = await repository.getHolidaysForMonth('ID', 2026, 5);
      expect(mayHolidays.length, 2);
      expect(mayHolidays.any((h) => h.date == '2026-05-01'), true);
      expect(mayHolidays.any((h) => h.date == '2026-05-14'), true);

      final juneHolidays = await repository.getHolidaysForMonth('ID', 2026, 6);
      expect(juneHolidays.length, 1);
      expect(juneHolidays.first.date, '2026-06-01');
    });

    test('retrieves single holiday by date string', () async {
      final sample = [
        PublicHoliday(date: '2026-12-25', localName: 'Hari Raya Natal', name: 'Christmas Day'),
      ];
      await repository.saveHolidays(sample);

      final holiday = await repository.getHolidayByDate('ID', '2026-12-25');
      expect(holiday, isNotNull);
      expect(holiday!.localName, 'Hari Raya Natal');

      final notFound = await repository.getHolidayByDate('ID', '2026-12-24');
      expect(notFound, isNull);
    });

    test('clears holidays correctly', () async {
      final sample = [
        PublicHoliday(date: '2026-01-01', localName: 'Tahun Baru', name: 'New Year'),
      ];
      await repository.saveHolidays(sample);
      expect(await repository.hasCachedHolidays('ID', 2026), true);

      await repository.clearHolidays('ID', 2026);
      expect(await repository.hasCachedHolidays('ID', 2026), false);
    });
  });

  group('HolidayService Intelligence Diagnostics', () {
    late AppDatabase appDb;
    late LocalHolidayRepository repository;
    late HolidayService service;

    setUp(() async {
      appDb = AppDatabase();
      await appDb.initInMemory();
      repository = LocalHolidayRepository(appDb: appDb);
      service = HolidayService(repository: repository);
    });

    tearDown(() async {
      await appDb.close();
    });

    test('falls back to embedded dataset when offline and database empty', () async {
      final holidays = await service.getHolidaysForYear(2026, countryCode: 'ID');
      expect(holidays.isNotEmpty, true);
      expect(holidays.any((h) => h.date == '2026-08-17'), true);

      // Verify it was cached in SQLite
      final cached = await repository.getHolidays('ID', 2026);
      expect(cached.isNotEmpty, true);
    });

    test('detectLongWeekends isolates 3-day and 4-day holidays', () {
      final holidays = [
        PublicHoliday(date: '2026-05-01', localName: 'Hari Buruh', name: 'Labour Day'), // Friday
        PublicHoliday(date: '2026-08-17', localName: 'HUT RI', name: 'Independence Day'), // Monday
        PublicHoliday(date: '2026-05-14', localName: 'Kenaikan Isa Almasih', name: 'Ascension'), // Thursday
        PublicHoliday(date: '2026-05-15', localName: 'Cuti Bersama', name: 'Joint', isCutiBersama: true),
      ];

      final longWeekends = service.detectLongWeekends(holidays);
      expect(longWeekends.length, 3);
      expect(longWeekends.any((h) => h.date == '2026-05-01'), true);
      expect(longWeekends.any((h) => h.date == '2026-08-17'), true);
      expect(longWeekends.any((h) => h.date == '2026-05-15'), true);
    });

    test('computePaydayAlignment detects Golden Weekend when payday precedes long holiday', () {
      final monthHolidays = [
        PublicHoliday(
          date: '2026-08-17', // Monday holiday
          localName: 'HUT RI Ke-81',
          name: 'Independence Day',
        ),
      ];

      // Payday on Friday August 14 (3 days before Monday holiday)
      final fridayPayday = DateTime(2026, 8, 14);
      final alignments = service.computePaydayAlignment(
        paydayDate: fridayPayday,
        monthHolidays: monthHolidays,
      );

      expect(alignments.any((a) => a.type == PaydayHolidayAlignmentType.goldenWeekend), true);
      final golden = alignments.firstWhere((a) => a.type == PaydayHolidayAlignmentType.goldenWeekend);
      expect(golden.isCelebratory, true);
    });

    test('computePaydayAlignment detects Early Payday when payday falls on a weekend', () {
      final monthHolidays = <PublicHoliday>[];

      // July 25, 2026 falls on a Saturday
      final weekendPayday = DateTime(2026, 7, 25);
      final alignments = service.computePaydayAlignment(
        paydayDate: weekendPayday,
        monthHolidays: monthHolidays,
      );

      expect(alignments.any((a) => a.type == PaydayHolidayAlignmentType.earlyPaydayExpected), true);
      final early = alignments.firstWhere((a) => a.type == PaydayHolidayAlignmentType.earlyPaydayExpected);
      expect(early.description, contains('earlier'));
    });

    test('computePaydayAlignment detects Cash Crunch when holiday is right before payday', () {
      final monthHolidays = [
        PublicHoliday(
          date: '2026-03-21', // Holiday 4 days before payday
          localName: 'Hari Raya Idul Fitri',
          name: 'Eid al-Fitr',
        ),
      ];

      // Payday on March 25
      final payday = DateTime(2026, 3, 25);
      final alignments = service.computePaydayAlignment(
        paydayDate: payday,
        monthHolidays: monthHolidays,
      );

      expect(alignments.any((a) => a.type == PaydayHolidayAlignmentType.prePaydayCashCrunch), true);
      final crunch = alignments.firstWhere((a) => a.type == PaydayHolidayAlignmentType.prePaydayCashCrunch);
      expect(crunch.isCautionary, true);
      expect(crunch.riskLevel, 'high');
    });

    test('computeSurgeWarnings computes festive surge vs long weekend surge', () {
      final reference = DateTime(2026, 3, 15);
      final holidays = [
        PublicHoliday(
          date: '2026-03-21', // 6 days away (Idul Fitri)
          localName: 'Hari Raya Idul Fitri 1447 H',
          name: 'Eid al-Fitr',
        ),
      ];

      final warnings = service.computeSurgeWarnings(
        referenceDate: reference,
        holidays: holidays,
        currentSafeToSpend: 4000000,
      );

      expect(warnings.isNotEmpty, true);
      final w = warnings.first;
      expect(w.severity, SurgeSeverity.extreme);
      expect(w.projectedSurgePercentage, 65);
      expect(w.suggestedReserveBuffer, 1500000.0);
    });
  });
}
