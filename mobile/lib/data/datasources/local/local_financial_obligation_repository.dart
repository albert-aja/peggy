import 'package:sqflite/sqflite.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/financial_obligation.dart';

/// Provides SQLite access for financial obligations (bills, subscriptions,
/// salary, credit card due dates, deposit maturity).
class LocalFinancialObligationRepository {
  final AppDatabase _appDatabase;

  LocalFinancialObligationRepository({AppDatabase? appDatabase})
      : _appDatabase = appDatabase ?? AppDatabase();

  Future<Database> get _db => _appDatabase.database;

  /// Returns all obligations for [userId] due on [date] (YYYY-MM-DD).
  Future<List<FinancialObligation>> getObligationsForDate(
    String userId,
    String date,
  ) async {
    final db = await _db;
    final rows = await db.query(
      'local_financial_obligations',
      where: 'user_id = ? AND due_date = ?',
      whereArgs: [userId, date],
      orderBy: 'due_time ASC, series_position ASC, created_at ASC',
    );
    return rows.map(FinancialObligation.fromMap).toList();
  }

  /// Returns all obligations for [userId] in [month] (YYYY-MM, e.g. '2026-10').
  Future<List<FinancialObligation>> getObligationsForMonth(
    String userId,
    String month,
  ) async {
    final db = await _db;
    final rows = await db.query(
      'local_financial_obligations',
      where: 'user_id = ? AND due_date LIKE ?',
      whereArgs: [userId, '$month%'],
      orderBy: 'due_date ASC, due_time ASC, series_position ASC',
    );
    return rows.map(FinancialObligation.fromMap).toList();
  }

  /// Returns all obligations for [userId].
  Future<List<FinancialObligation>> getAllObligations(String userId) async {
    final db = await _db;
    final rows = await db.query(
      'local_financial_obligations',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'due_date ASC, series_position ASC',
    );
    return rows.map(FinancialObligation.fromMap).toList();
  }

  /// Returns active / unresolved obligations (pending, dueToday, overdue).
  Future<List<FinancialObligation>> getPendingObligations(String userId) async {
    final db = await _db;
    final rows = await db.query(
      'local_financial_obligations',
      where: "user_id = ? AND status IN ('pending', 'dueToday', 'overdue')",
      whereArgs: [userId],
      orderBy: 'due_date ASC',
    );
    return rows.map(FinancialObligation.fromMap).toList();
  }

  /// Returns single obligation by id.
  Future<FinancialObligation?> getObligationById(String id) async {
    final db = await _db;
    final rows = await db.query(
      'local_financial_obligations',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return FinancialObligation.fromMap(rows.first);
  }

  /// Saves or replaces a single obligation.
  Future<void> saveObligation(FinancialObligation obligation) async {
    final db = await _db;
    await db.insert(
      'local_financial_obligations',
      obligation.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Batch saves multiple obligations (e.g. pre-generated recurring occurrences).
  Future<void> saveAllObligations(List<FinancialObligation> obligations) async {
    if (obligations.isEmpty) return;
    final db = await _db;
    final batch = db.batch();
    for (final ob in obligations) {
      batch.insert(
        'local_financial_obligations',
        ob.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  /// Updates an obligation.
  Future<void> updateObligation(FinancialObligation obligation) async {
    final db = await _db;
    await db.update(
      'local_financial_obligations',
      obligation.toMap(),
      where: 'id = ?',
      whereArgs: [obligation.id],
    );
  }

  /// Marks an obligation as fulfilled and links the transaction.
  Future<void> markFulfilled(
    String id,
    String transactionId,
    DateTime fulfilledAt,
  ) async {
    final db = await _db;
    await db.update(
      'local_financial_obligations',
      {
        'status': ObligationStatus.fulfilled.value,
        'linked_transaction_id': transactionId,
        'fulfilled_at': fulfilledAt.toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Deletes a single obligation occurrence.
  Future<void> deleteObligation(String id) async {
    final db = await _db;
    await db.delete(
      'local_financial_obligations',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Deletes all obligations in a recurring series.
  Future<void> deleteSeries(String seriesId) async {
    final db = await _db;
    await db.delete(
      'local_financial_obligations',
      where: 'series_id = ?',
      whereArgs: [seriesId],
    );
  }

  /// Returns set of dates in [month] with at least one active obligation.
  Future<Set<String>> getActiveDatesForMonth(String userId, String month) async {
    final db = await _db;
    final rows = await db.rawQuery(
      '''
      SELECT DISTINCT due_date
      FROM local_financial_obligations
      WHERE user_id = ?
        AND due_date LIKE ?
        AND status NOT IN ('cancelled', 'skipped', 'paused', 'expired')
      ''',
      [userId, '$month%'],
    );
    return rows.map((r) => r['due_date'] as String).toSet();
  }
}
