import 'package:peggy/data/models/public_holiday.dart';

/// Embedded offline dataset of Indonesian national public holidays ("Tanggal Merah")
/// and collective leave ("Cuti Bersama") based on official Joint Ministerial Decrees (SKB 3 Menteri).
/// Ensures zero-latency offline performance and bulletproof resilience if Nager.Date API is unreachable.
class IndonesianHolidaysFallback {
  static List<PublicHoliday> getHolidaysForYear(int year) {
    switch (year) {
      case 2024:
        return _holidays2024;
      case 2025:
        return _holidays2025;
      case 2026:
        return _holidays2026;
      case 2027:
        return _holidays2027;
      default:
        // Generic fallback for any other year
        return [
          PublicHoliday(
            date: '$year-01-01',
            localName: 'Tahun Baru $year Masehi',
            name: "New Year's Day",
            fixed: true,
          ),
          PublicHoliday(
            date: '$year-05-01',
            localName: 'Hari Buruh Internasional',
            name: 'Labour Day',
            fixed: true,
          ),
          PublicHoliday(
            date: '$year-06-01',
            localName: 'Hari Lahir Pancasila',
            name: 'Pancasila Day',
            fixed: true,
          ),
          PublicHoliday(
            date: '$year-08-17',
            localName: 'Hari Proklamasi Kemerdekaan RI',
            name: 'Independence Day',
            fixed: true,
          ),
          PublicHoliday(
            date: '$year-12-25',
            localName: 'Hari Raya Natal',
            name: 'Christmas Day',
            fixed: true,
          ),
        ];
    }
  }

  static final List<PublicHoliday> _holidays2026 = [
    PublicHoliday(
      date: '2026-01-01',
      localName: 'Tahun Baru 2026 Masehi',
      name: "New Year's Day",
      fixed: true,
    ),
    PublicHoliday(
      date: '2026-01-16',
      localName: "Isra Mi'raj Nabi Muhammad SAW",
      name: "The Prophet's Ascension",
    ),
    PublicHoliday(
      date: '2026-02-17',
      localName: 'Tahun Baru Imlek 2577 Kongzili',
      name: 'Chinese New Year',
    ),
    PublicHoliday(
      date: '2026-03-20',
      localName: 'Hari Suci Nyepi (Tahun Baru Saka 1948)',
      name: 'Bali Day of Silence',
    ),
    PublicHoliday(
      date: '2026-03-21',
      localName: 'Hari Raya Idul Fitri 1447 H (Hari Ke-1)',
      name: 'Eid al-Fitr (Day 1)',
    ),
    PublicHoliday(
      date: '2026-03-22',
      localName: 'Hari Raya Idul Fitri 1447 H (Hari Ke-2)',
      name: 'Eid al-Fitr (Day 2)',
    ),
    PublicHoliday(
      date: '2026-03-23',
      localName: 'Cuti Bersama Idul Fitri 1447 H',
      name: 'Eid al-Fitr Joint Holiday',
      isCutiBersama: true,
    ),
    PublicHoliday(
      date: '2026-03-24',
      localName: 'Cuti Bersama Idul Fitri 1447 H',
      name: 'Eid al-Fitr Joint Holiday',
      isCutiBersama: true,
    ),
    PublicHoliday(
      date: '2026-04-03',
      localName: 'Wafat Isa Almasih (Jumat Agung)',
      name: 'Good Friday',
    ),
    PublicHoliday(
      date: '2026-04-05',
      localName: 'Hari Paskah',
      name: 'Easter Sunday',
    ),
    PublicHoliday(
      date: '2026-05-01',
      localName: 'Hari Buruh Internasional',
      name: 'Labour Day',
      fixed: true,
    ),
    PublicHoliday(
      date: '2026-05-14',
      localName: 'Kenaikan Isa Almasih',
      name: 'Ascension Day',
    ),
    PublicHoliday(
      date: '2026-05-15',
      localName: 'Cuti Bersama Kenaikan Isa Almasih',
      name: 'Ascension Day Joint Holiday',
      isCutiBersama: true,
    ),
    PublicHoliday(
      date: '2026-05-27',
      localName: 'Hari Raya Idul Adha 1447 H',
      name: 'Eid al-Adha',
    ),
    PublicHoliday(
      date: '2026-05-31',
      localName: 'Hari Raya Waisak 2570 BE',
      name: 'Vesak Day',
    ),
    PublicHoliday(
      date: '2026-06-01',
      localName: 'Hari Lahir Pancasila',
      name: 'Pancasila Day',
      fixed: true,
    ),
    PublicHoliday(
      date: '2026-06-16',
      localName: 'Tahun Baru Islam 1448 Hijriah',
      name: 'Islamic New Year',
    ),
    PublicHoliday(
      date: '2026-08-17',
      localName: 'Hari Ulang Tahun Kemerdekaan RI Ke-81',
      name: 'Independence Day',
      fixed: true,
    ),
    PublicHoliday(
      date: '2026-08-25',
      localName: 'Maulid Nabi Muhammad SAW',
      name: "The Prophet's Birthday",
    ),
    PublicHoliday(
      date: '2026-12-25',
      localName: 'Hari Raya Natal',
      name: 'Christmas Day',
      fixed: true,
    ),
    PublicHoliday(
      date: '2026-12-26',
      localName: 'Cuti Bersama Hari Raya Natal',
      name: 'Christmas Joint Holiday',
      isCutiBersama: true,
    ),
  ];

  static final List<PublicHoliday> _holidays2025 = [
    PublicHoliday(date: '2025-01-01', localName: 'Tahun Baru 2025 Masehi', name: "New Year's Day", fixed: true),
    PublicHoliday(date: '2025-01-27', localName: "Isra Mi'raj Nabi Muhammad SAW", name: "The Prophet's Ascension"),
    PublicHoliday(date: '2025-01-29', localName: 'Tahun Baru Imlek 2576 Kongzili', name: 'Chinese New Year'),
    PublicHoliday(date: '2025-03-29', localName: 'Hari Suci Nyepi (Tahun Baru Saka 1947)', name: 'Bali Day of Silence'),
    PublicHoliday(date: '2025-03-31', localName: 'Hari Raya Idul Fitri 1446 H', name: 'Eid al-Fitr'),
    PublicHoliday(date: '2025-04-01', localName: 'Hari Raya Idul Fitri 1446 H', name: 'Eid al-Fitr'),
    PublicHoliday(date: '2025-04-18', localName: 'Wafat Isa Almasih (Jumat Agung)', name: 'Good Friday'),
    PublicHoliday(date: '2025-05-01', localName: 'Hari Buruh Internasional', name: 'Labour Day', fixed: true),
    PublicHoliday(date: '2025-05-12', localName: 'Hari Raya Waisak 2569 BE', name: 'Vesak Day'),
    PublicHoliday(date: '2025-05-29', localName: 'Kenaikan Isa Almasih', name: 'Ascension Day'),
    PublicHoliday(date: '2025-06-01', localName: 'Hari Lahir Pancasila', name: 'Pancasila Day', fixed: true),
    PublicHoliday(date: '2025-06-06', localName: 'Hari Raya Idul Adha 1446 H', name: 'Eid al-Adha'),
    PublicHoliday(date: '2025-06-27', localName: 'Tahun Baru Islam 1447 H', name: 'Islamic New Year'),
    PublicHoliday(date: '2025-08-17', localName: 'Hari Kemerdekaan RI Ke-80', name: 'Independence Day', fixed: true),
    PublicHoliday(date: '2025-09-05', localName: 'Maulid Nabi Muhammad SAW', name: "The Prophet's Birthday"),
    PublicHoliday(date: '2025-12-25', localName: 'Hari Raya Natal', name: 'Christmas Day', fixed: true),
  ];

  static final List<PublicHoliday> _holidays2024 = [
    PublicHoliday(date: '2024-01-01', localName: 'Tahun Baru 2024 Masehi', name: "New Year's Day", fixed: true),
    PublicHoliday(date: '2024-02-08', localName: "Isra Mi'raj Nabi Muhammad SAW", name: "The Prophet's Ascension"),
    PublicHoliday(date: '2024-02-10', localName: 'Tahun Baru Imlek 2575 Kongzili', name: 'Chinese New Year'),
    PublicHoliday(date: '2024-03-11', localName: 'Hari Suci Nyepi Saka 1946', name: 'Bali Day of Silence'),
    PublicHoliday(date: '2024-03-29', localName: 'Wafat Isa Almasih', name: 'Good Friday'),
    PublicHoliday(date: '2024-04-10', localName: 'Hari Raya Idul Fitri 1445 H', name: 'Eid al-Fitr'),
    PublicHoliday(date: '2024-04-11', localName: 'Hari Raya Idul Fitri 1445 H', name: 'Eid al-Fitr'),
    PublicHoliday(date: '2024-05-01', localName: 'Hari Buruh Internasional', name: 'Labour Day', fixed: true),
    PublicHoliday(date: '2024-05-09', localName: 'Kenaikan Isa Almasih', name: 'Ascension Day'),
    PublicHoliday(date: '2024-05-23', localName: 'Hari Raya Waisak 2568 BE', name: 'Vesak Day'),
    PublicHoliday(date: '2024-06-01', localName: 'Hari Lahir Pancasila', name: 'Pancasila Day', fixed: true),
    PublicHoliday(date: '2024-06-17', localName: 'Hari Raya Idul Adha 1445 H', name: 'Eid al-Adha'),
    PublicHoliday(date: '2024-07-07', localName: 'Tahun Baru Islam 1446 H', name: 'Islamic New Year'),
    PublicHoliday(date: '2024-08-17', localName: 'Hari Kemerdekaan RI Ke-79', name: 'Independence Day', fixed: true),
    PublicHoliday(date: '2024-09-16', localName: 'Maulid Nabi Muhammad SAW', name: "The Prophet's Birthday"),
    PublicHoliday(date: '2024-12-25', localName: 'Hari Raya Natal', name: 'Christmas Day', fixed: true),
  ];

  static final List<PublicHoliday> _holidays2027 = [
    PublicHoliday(date: '2027-01-01', localName: 'Tahun Baru 2027 Masehi', name: "New Year's Day", fixed: true),
    PublicHoliday(date: '2027-01-05', localName: "Isra Mi'raj Nabi Muhammad SAW", name: "The Prophet's Ascension"),
    PublicHoliday(date: '2027-02-06', localName: 'Tahun Baru Imlek 2578 Kongzili', name: 'Chinese New Year'),
    PublicHoliday(date: '2027-03-09', localName: 'Hari Raya Idul Fitri 1448 H', name: 'Eid al-Fitr'),
    PublicHoliday(date: '2027-03-10', localName: 'Hari Raya Idul Fitri 1448 H', name: 'Eid al-Fitr'),
    PublicHoliday(date: '2027-03-26', localName: 'Wafat Isa Almasih', name: 'Good Friday'),
    PublicHoliday(date: '2027-05-01', localName: 'Hari Buruh Internasional', name: 'Labour Day', fixed: true),
    PublicHoliday(date: '2027-05-06', localName: 'Kenaikan Isa Almasih', name: 'Ascension Day'),
    PublicHoliday(date: '2027-05-16', localName: 'Hari Raya Idul Adha 1448 H', name: 'Eid al-Adha'),
    PublicHoliday(date: '2027-05-20', localName: 'Hari Raya Waisak 2571 BE', name: 'Vesak Day'),
    PublicHoliday(date: '2027-06-01', localName: 'Hari Lahir Pancasila', name: 'Pancasila Day', fixed: true),
    PublicHoliday(date: '2027-06-06', localName: 'Tahun Baru Islam 1449 H', name: 'Islamic New Year'),
    PublicHoliday(date: '2027-08-17', localName: 'Hari Kemerdekaan RI Ke-82', name: 'Independence Day', fixed: true),
    PublicHoliday(date: '2027-08-15', localName: 'Maulid Nabi Muhammad SAW', name: "The Prophet's Birthday"),
    PublicHoliday(date: '2027-12-25', localName: 'Hari Raya Natal', name: 'Christmas Day', fixed: true),
  ];
}
