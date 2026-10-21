import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/holiday_intelligence_models.dart';
import 'package:peggy/data/models/public_holiday.dart';

void main() {
  group('PublicHoliday Model Tests', () {
    test('initializes with default and computed properties', () {
      final holiday = PublicHoliday(
        date: '2026-08-17',
        localName: 'Hari Ulang Tahun Kemerdekaan RI Ke-81',
        name: 'Independence Day',
        countryCode: 'ID',
        fixed: true,
      );

      expect(holiday.date, '2026-08-17');
      expect(holiday.localName, 'Hari Ulang Tahun Kemerdekaan RI Ke-81');
      expect(holiday.name, 'Independence Day');
      expect(holiday.countryCode, 'ID');
      expect(holiday.fixed, true);
      expect(holiday.year, 2026);
      expect(holiday.dateTime.year, 2026);
      expect(holiday.dateTime.month, 8);
      expect(holiday.dateTime.day, 17);

      // 2026-08-17 is a Monday -> Long Weekend!
      expect(holiday.weekday, DateTime.monday);
      expect(holiday.isWeekend, false);
      expect(holiday.isLongWeekend, true);
    });

    test('detects long weekends for Friday, Monday, and Cuti Bersama', () {
      // Friday holiday (2026-05-01: Labour Day)
      final fridayHoliday = PublicHoliday(
        date: '2026-05-01',
        localName: 'Hari Buruh Internasional',
        name: 'Labour Day',
      );
      expect(fridayHoliday.weekday, DateTime.friday);
      expect(fridayHoliday.isLongWeekend, true);

      // Wednesday holiday without cuti bersama (2026-06-16: Islamic New Year)
      final wednesdayHoliday = PublicHoliday(
        date: '2026-06-16',
        localName: 'Tahun Baru Islam 1448 H',
        name: 'Islamic New Year',
      );
      expect(wednesdayHoliday.weekday, DateTime.tuesday); // In 2026, June 16 is Tuesday
      expect(wednesdayHoliday.isLongWeekend, false);

      // Cuti Bersama marked holiday
      final cutiHoliday = PublicHoliday(
        date: '2026-03-23',
        localName: 'Cuti Bersama Idul Fitri',
        name: 'Joint Holiday',
        isCutiBersama: true,
      );
      expect(cutiHoliday.isLongWeekend, true);
    });

    test('round-trip serialization with Nager.Date API JSON', () {
      final json = {
        'date': '2026-01-01',
        'localName': 'Tahun Baru Masehi',
        'name': "New Year's Day",
        'countryCode': 'ID',
        'fixed': false,
        'global': true,
        'types': ['Public'],
      };

      final holiday = PublicHoliday.fromJson(json);
      expect(holiday.date, '2026-01-01');
      expect(holiday.localName, 'Tahun Baru Masehi');
      expect(holiday.name, "New Year's Day");
      expect(holiday.countryCode, 'ID');
      expect(holiday.types, ['Public']);

      final serialized = holiday.toJson();
      expect(serialized['date'], '2026-01-01');
      expect(serialized['localName'], 'Tahun Baru Masehi');
      expect(serialized['name'], "New Year's Day");
      expect(serialized['countryCode'], 'ID');
    });

    test('round-trip serialization with SQLite Map', () {
      final holiday = PublicHoliday(
        id: 'ID_2026-12-25_12345',
        date: '2026-12-25',
        localName: 'Hari Raya Natal',
        name: 'Christmas Day',
        countryCode: 'ID',
        fixed: true,
        globalHoliday: true,
        types: const ['Public', 'Religious'],
        isCutiBersama: false,
        year: 2026,
      );

      final map = holiday.toMap();
      expect(map['id'], 'ID_2026-12-25_12345');
      expect(map['date'], '2026-12-25');
      expect(map['local_name'], 'Hari Raya Natal');
      expect(map['name'], 'Christmas Day');
      expect(map['country_code'], 'ID');
      expect(map['fixed'], 1);
      expect(map['global_holiday'], 1);
      expect(map['is_cuti_bersama'], 0);

      final restored = PublicHoliday.fromMap(map);
      expect(restored.id, holiday.id);
      expect(restored.date, holiday.date);
      expect(restored.localName, holiday.localName);
      expect(restored.name, holiday.name);
      expect(restored.countryCode, holiday.countryCode);
      expect(restored.fixed, true);
      expect(restored.types, ['Public', 'Religious']);
    });

    test('copyWith updates specified fields only', () {
      final holiday = PublicHoliday(
        date: '2026-05-14',
        localName: 'Kenaikan Isa Almasih',
        name: 'Ascension Day',
      );

      final modified = holiday.copyWith(
        localName: 'Hari Kenaikan Yesus Kristus',
        isCutiBersama: true,
      );

      expect(modified.date, '2026-05-14');
      expect(modified.localName, 'Hari Kenaikan Yesus Kristus');
      expect(modified.name, 'Ascension Day');
      expect(modified.isCutiBersama, true);
    });
  });

  group('Holiday Intelligence Models Tests', () {
    test('PaydayHolidayAlignment flags celebratory vs cautionary alerts', () {
      final holiday = PublicHoliday(
        date: '2026-08-17',
        localName: 'HUT RI Ke-81',
        name: 'Independence Day',
      );

      final goldenWeekend = PaydayHolidayAlignment(
        type: PaydayHolidayAlignmentType.goldenWeekend,
        title: 'Golden Long Weekend',
        description: 'Payday on Friday connects with holiday',
        paydayDate: DateTime(2026, 8, 14),
        holiday: holiday,
        daysDifference: 3,
        recommendation: 'Cap discretionary spending',
      );
      expect(goldenWeekend.isCelebratory, true);
      expect(goldenWeekend.isCautionary, false);

      final cashCrunch = PaydayHolidayAlignment(
        type: PaydayHolidayAlignmentType.prePaydayCashCrunch,
        title: 'Pre-Payday Cash Crunch',
        description: 'Holiday right before payday',
        paydayDate: DateTime(2026, 8, 25),
        holiday: holiday,
        daysDifference: -8,
        recommendation: 'Maintain minimum buffer',
      );
      expect(cashCrunch.isCelebratory, false);
      expect(cashCrunch.isCautionary, true);
    });

    test('HolidaySurgeWarning severity labels and category breakdown', () {
      final holiday = PublicHoliday(
        date: '2026-03-21',
        localName: 'Hari Raya Idul Fitri',
        name: 'Eid al-Fitr',
      );

      final warning = HolidaySurgeWarning(
        holiday: holiday,
        daysUntilHoliday: 4,
        severity: SurgeSeverity.extreme,
        projectedSurgePercentage: 65,
        highRiskCategories: const ['Food & Dining', 'Travel & Mudik', 'Gifts'],
        recommendedSpendingCap: 2500000,
        suggestedReserveBuffer: 1500000,
        advisoryMessage: 'Festive season surge ahead',
      );

      expect(warning.severityLabel, contains('+65%'));
      expect(warning.highRiskCategories.length, 3);
      expect(warning.suggestedReserveBuffer, 1500000);
    });
  });
}
