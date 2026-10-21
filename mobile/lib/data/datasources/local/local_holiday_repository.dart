import 'package:sqflite/sqflite.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/public_holiday.dart';

/// Local SQLite repository for public holidays and Tanggal Merah.
/// Caches Nager.Date API responses for offline access and instant calendar rendering.
class LocalHolidayRepository {
  final AppDatabase _appDb;

  LocalHolidayRepository({AppDatabase? appDb})
      : _appDb = appDb ?? AppDatabase();

  Future<Database> get _db async => await _appDb.database;

  /// Saves a list of public holidays in a single atomic batch transaction.
  Future<void> saveHolidays(List<PublicHoliday> holidays) async {
    if (holidays.isEmpty) return;
    final db = await _db;
    final batch = db.batch();

    for (final holiday in holidays) {
      batch.insert(
        'local_public_holidays',
        holiday.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
  }

  /// Retrieves all cached holidays for a given country and year ordered by date ascending.
  Future<List<PublicHoliday>> getHolidays(String countryCode, int year) async {
    final db = await _db;
    final results = await db.query(
      'local_public_holidays',
      where: 'country_code = ? AND year = ?',
      whereArgs: [countryCode.toUpperCase(), year],
      orderBy: 'date ASC',
    );

    return results.map((m) => PublicHoliday.fromMap(m)).toList();
  }

  /// Retrieves all cached holidays for a specific month (e.g. year: 2026, month: 8).
  Future<List<PublicHoliday>> getHolidaysForMonth(
    String countryCode,
    int year,
    int month,
  ) async {
    final db = await _db;
    final monthStr = month.toString().padLeft(2, '0');
    final pattern = '$year-$monthStr-%';

    final results = await db.query(
      'local_public_holidays',
      where: 'country_code = ? AND date LIKE ?',
      whereArgs: [countryCode.toUpperCase(), pattern],
      orderBy: 'date ASC',
    );

    return results.map((m) => PublicHoliday.fromMap(m)).toList();
  }

  /// Retrieves a holiday for a specific date (YYYY-MM-DD), if any exists.
  Future<PublicHoliday?> getHolidayByDate(
    String countryCode,
    String dateStr,
  ) async {
    final db = await _db;
    final results = await db.query(
      'local_public_holidays',
      where: 'country_code = ? AND date = ?',
      whereArgs: [countryCode.toUpperCase(), dateStr],
      limit: 1,
    );

    if (results.isEmpty) return null;
    return PublicHoliday.fromMap(results.first);
  }

  /// Checks if cached holidays exist for the specified country and year.
  Future<bool> hasCachedHolidays(String countryCode, int year) async {
    final db = await _db;
    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM local_public_holidays WHERE country_code = ? AND year = ?',
        [countryCode.toUpperCase(), year],
      ),
    );
    return (count ?? 0) > 0;
  }

  /// Clears cached holidays for a specific country and year.
  Future<void> clearHolidays(String countryCode, int year) async {
    final db = await _db;
    await db.delete(
      'local_public_holidays',
      where: 'country_code = ? AND year = ?',
      whereArgs: [countryCode.toUpperCase(), year],
    );
  }

  /// Clears all cached holidays (useful for testing or full catalog reload).
  Future<void> clearAll() async {
    final db = await _db;
    await db.delete('local_public_holidays');
  }
}
