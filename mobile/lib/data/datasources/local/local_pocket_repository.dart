import 'package:sqflite/sqflite.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/subpocket.dart';
import 'package:peggy/data/models/sync_outbox_item.dart';
import 'package:peggy/domain/repositories/pocket_repository.dart';

class LocalPocketRepository implements IPocketRepository {
  final AppDatabase _appDatabase;

  LocalPocketRepository({AppDatabase? appDatabase})
      : _appDatabase = appDatabase ?? AppDatabase();

  Future<Database> get _db => _appDatabase.database;

  /// Retrieve all active pockets for a user
  Future<List<Pocket>> getPockets(String userId) async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'local_pockets',
      where: 'user_id = ? AND is_deleted = 0',
      whereArgs: [userId],
      orderBy: 'created_at ASC',
    );
    return maps.map((m) => Pocket.fromMap(m)).toList();
  }

  /// Retrieve a pocket by ID
  Future<Pocket?> getPocketById(String id, String userId) async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'local_pockets',
      where: 'id = ? AND user_id = ? AND is_deleted = 0',
      whereArgs: [id, userId],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Pocket.fromMap(maps.first);
  }

  /// Batch overwrite/save all pockets for a user from server sync
  Future<void> saveAllPockets(List<Pocket> pockets, String userId) async {
    final db = await _db;
    await db.transaction((txn) async {
      for (final p in pockets) {
        await txn.insert(
          'local_pockets',
          p.toMap(userId: userId, syncStatus: 'synced'),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  /// Atomically write a new pocket and its outbox sync record
  Future<void> savePocketWithOutbox(
    Pocket pocket,
    String userId,
    SyncOutboxItem outboxItem,
  ) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.insert(
        'local_pockets',
        pocket.toMap(userId: userId, syncStatus: 'pending'),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'sync_outbox',
        outboxItem.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  /// Atomically update an existing pocket and append an UPDATE outbox item
  Future<void> updatePocketWithOutbox(
    Pocket pocket,
    String userId,
    SyncOutboxItem outboxItem,
  ) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.update(
        'local_pockets',
        pocket.toMap(userId: userId, syncStatus: 'pending'),
        where: 'id = ? AND user_id = ?',
        whereArgs: [pocket.id, userId],
      );
      await txn.insert(
        'sync_outbox',
        outboxItem.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  /// Atomically soft-delete a pocket and append a DELETE outbox item (if provided)
  @override
  Future<void> deletePocketWithOutbox(
    String id,
    String userId,
    SyncOutboxItem? outboxItem,
  ) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.update(
        'local_pockets',
        {
          'is_deleted': 1,
          'sync_status': 'pending',
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ? AND user_id = ?',
        whereArgs: [id, userId],
      );
      if (outboxItem != null) {
        await txn.insert(
          'sync_outbox',
          outboxItem.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  /// Simple soft-delete for a pocket without outbox item
  @override
  Future<void> deletePocket(String id, String userId) async {
    final db = await _db;
    await db.update(
      'local_pockets',
      {
        'is_deleted': 1,
        'sync_status': 'pending',
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
  }

  // ============ SUBPOCKET OPERATIONS ============

  /// Retrieve all active subpockets for a pocket
  @override
  Future<List<Subpocket>> getSubpockets(String pocketId) async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'local_subpockets',
      where: 'pocket_id = ? AND is_deleted = 0',
      whereArgs: [pocketId],
      orderBy: 'created_at ASC',
    );
    return maps.map((m) => Subpocket.fromMap(m)).toList();
  }

  /// Retrieve all active subpockets across all pockets
  @override
  Future<List<Subpocket>> getAllSubpockets() async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'local_subpockets',
      where: 'is_deleted = 0',
      orderBy: 'created_at ASC',
    );
    return maps.map((m) => Subpocket.fromMap(m)).toList();
  }

  /// Retrieve all subpockets whose parent pocket_id is NOT in the list of valid pocket IDs
  @override
  Future<List<Subpocket>> getOrphanSubpockets(List<String> validPocketIds) async {
    final db = await _db;
    if (validPocketIds.isEmpty) {
      final List<Map<String, dynamic>> maps = await db.query(
        'local_subpockets',
        where: 'is_deleted = 0',
        orderBy: 'created_at ASC',
      );
      return maps.map((m) => Subpocket.fromMap(m)).toList();
    }
    final placeholders = List.filled(validPocketIds.length, '?').join(',');
    final List<Map<String, dynamic>> maps = await db.query(
      'local_subpockets',
      where: 'is_deleted = 0 AND pocket_id NOT IN ($placeholders)',
      whereArgs: validPocketIds,
      orderBy: 'created_at ASC',
    );
    return maps.map((m) => Subpocket.fromMap(m)).toList();
  }

  /// Save or replace a subpocket
  @override
  Future<void> saveSubpocket(Subpocket subpocket) async {
    final db = await _db;
    await db.insert(
      'local_subpockets',
      subpocket.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Batch overwrite subpockets for a pocket from server sync
  @override
  Future<void> saveAllSubpockets(List<Subpocket> subpockets, String pocketId) async {
    final db = await _db;
    await db.transaction((txn) async {
      for (final s in subpockets) {
        await txn.insert(
          'local_subpockets',
          s.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  /// Update a subpocket
  @override
  Future<void> updateSubpocket(Subpocket subpocket) async {
    final db = await _db;
    await db.update(
      'local_subpockets',
      subpocket.toMap(),
      where: 'id = ?',
      whereArgs: [subpocket.id],
    );
  }

  /// Soft delete a subpocket
  @override
  Future<void> deleteSubpocket(String id) async {
    final db = await _db;
    await db.update(
      'local_subpockets',
      {
        'is_deleted': 1,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Soft delete multiple subpockets
  @override
  Future<void> deleteSubpockets(List<String> ids) async {
    if (ids.isEmpty) return;
    final db = await _db;
    final placeholders = List.filled(ids.length, '?').join(',');
    await db.update(
      'local_subpockets',
      {
        'is_deleted': 1,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id IN ($placeholders)',
      whereArgs: ids,
    );
  }
}
