import 'package:sqflite/sqflite.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/reconciliation_record.dart';

abstract class IReconciliationRepository {
  Future<void> saveReconciliation(ReconciliationRecord record);
  Future<List<ReconciliationRecord>> getReconciliations(String pocketId, {int limit = 50});
  Future<ReconciliationRecord?> getLatestReconciliation(String pocketId);
  Future<List<ReconciliationRecord>> getAllReconciliations(String userId, {int limit = 100});
}

class LocalReconciliationRepository implements IReconciliationRepository {
  final AppDatabase _appDatabase;

  LocalReconciliationRepository({AppDatabase? appDatabase})
      : _appDatabase = appDatabase ?? AppDatabase();

  Future<Database> get _db => _appDatabase.database;

  @override
  Future<void> saveReconciliation(ReconciliationRecord record) async {
    final db = await _db;
    await db.insert(
      'local_reconciliations',
      record.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<List<ReconciliationRecord>> getReconciliations(String pocketId, {int limit = 50}) async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'local_reconciliations',
      where: 'pocket_id = ?',
      whereArgs: [pocketId],
      orderBy: 'reconciled_at DESC',
      limit: limit,
    );
    return maps.map((m) => ReconciliationRecord.fromMap(m)).toList();
  }

  @override
  Future<ReconciliationRecord?> getLatestReconciliation(String pocketId) async {
    final list = await getReconciliations(pocketId, limit: 1);
    if (list.isEmpty) return null;
    return list.first;
  }

  @override
  Future<List<ReconciliationRecord>> getAllReconciliations(String userId, {int limit = 100}) async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'local_reconciliations',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'reconciled_at DESC',
      limit: limit,
    );
    return maps.map((m) => ReconciliationRecord.fromMap(m)).toList();
  }
}
