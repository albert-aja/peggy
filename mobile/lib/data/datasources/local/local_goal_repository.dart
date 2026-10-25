import 'package:sqflite/sqflite.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/goal.dart';

abstract class IGoalRepository {
  Future<List<Goal>> getGoals(String userId);
  Future<Goal?> getGoalById(String id, String userId);
  Future<void> saveGoal(Goal goal, String userId);
  Future<void> saveAllGoals(List<Goal> goals, String userId);
  Future<void> deleteGoal(String id, String userId);
  Future<void> updateGoalAllocation(String id, double newAllocated, String userId);
  Future<List<Goal>> getOrphanGoals(List<String> validPocketIds, String userId) async => [];
}

class LocalGoalRepository implements IGoalRepository {
  final AppDatabase _appDatabase;

  LocalGoalRepository({AppDatabase? appDatabase})
      : _appDatabase = appDatabase ?? AppDatabase();

  Future<Database> get _db => _appDatabase.database;

  @override
  Future<List<Goal>> getGoals(String userId) async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'local_goals',
      where: 'user_id = ? AND is_deleted = 0',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
    return maps.map((m) => Goal.fromMap(m)).toList();
  }

  @override
  Future<Goal?> getGoalById(String id, String userId) async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'local_goals',
      where: 'id = ? AND user_id = ? AND is_deleted = 0',
      whereArgs: [id, userId],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Goal.fromMap(maps.first);
  }

  @override
  Future<void> saveGoal(Goal goal, String userId) async {
    final db = await _db;
    await db.insert(
      'local_goals',
      goal.toMap(overrideUserId: userId),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> saveAllGoals(List<Goal> goals, String userId) async {
    final db = await _db;
    await db.transaction((txn) async {
      for (final g in goals) {
        await txn.insert(
          'local_goals',
          g.toMap(overrideUserId: userId),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  @override
  Future<void> deleteGoal(String id, String userId) async {
    final db = await _db;
    await db.update(
      'local_goals',
      {
        'is_deleted': 1,
        'sync_status': 'pending',
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
  }

  @override
  Future<void> updateGoalAllocation(String id, double newAllocated, String userId) async {
    final db = await _db;
    await db.update(
      'local_goals',
      {
        'allocated_amount': newAllocated,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
  }

  @override
  Future<List<Goal>> getOrphanGoals(List<String> validPocketIds, String userId) async {
    final db = await _db;
    if (validPocketIds.isEmpty) {
      final List<Map<String, dynamic>> maps = await db.query(
        'local_goals',
        where: "user_id = ? AND is_deleted = 0 AND pocket_id IS NOT NULL AND pocket_id != ''",
        whereArgs: [userId],
        orderBy: 'created_at DESC',
      );
      return maps.map((m) => Goal.fromMap(m)).toList();
    }
    final placeholders = List.filled(validPocketIds.length, '?').join(',');
    final List<Map<String, dynamic>> maps = await db.query(
      'local_goals',
      where: "user_id = ? AND is_deleted = 0 AND pocket_id IS NOT NULL AND pocket_id != '' AND pocket_id NOT IN ($placeholders)",
      whereArgs: [userId, ...validPocketIds],
      orderBy: 'created_at DESC',
    );
    return maps.map((m) => Goal.fromMap(m)).toList();
  }
}
