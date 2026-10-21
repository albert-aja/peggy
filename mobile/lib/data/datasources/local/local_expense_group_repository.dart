import 'package:sqflite/sqflite.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/expense_group.dart';
import 'package:peggy/domain/repositories/expense_group_repository.dart';

/// Local SQLite implementation of IExpenseGroupRepository
class LocalExpenseGroupRepository implements IExpenseGroupRepository {
  final AppDatabase _appDatabase;

  LocalExpenseGroupRepository({AppDatabase? appDatabase})
      : _appDatabase = appDatabase ?? AppDatabase();

  Future<Database> get _db => _appDatabase.database;

  @override
  Future<List<ExpenseGroup>> getGroups(String userId) async {
    final db = await _db;
    final groupRows = await db.query(
      'local_expense_groups',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );

    final List<ExpenseGroup> loaded = [];
    for (final row in groupRows) {
      final groupId = row['id'] as String;
      final txIds = await getGroupTransactionIds(groupId);
      loaded.add(ExpenseGroup.fromMap(row, transactionIds: txIds));
    }
    return loaded;
  }

  @override
  Future<ExpenseGroup?> getGroupById(String id) async {
    final db = await _db;
    final rows = await db.query(
      'local_expense_groups',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final txIds = await getGroupTransactionIds(id);
    return ExpenseGroup.fromMap(rows.first, transactionIds: txIds);
  }

  @override
  Future<void> saveGroup(ExpenseGroup group) async {
    final db = await _db;
    await db.insert(
      'local_expense_groups',
      group.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> updateGroup(ExpenseGroup group) async {
    final db = await _db;
    await db.update(
      'local_expense_groups',
      group.toMap(),
      where: 'id = ?',
      whereArgs: [group.id],
    );
  }

  @override
  Future<void> deleteGroup(String id) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete(
        'local_expense_groups',
        where: 'id = ?',
        whereArgs: [id],
      );
      await txn.delete(
        'local_group_transactions',
        where: 'group_id = ?',
        whereArgs: [id],
      );
    });
  }

  @override
  Future<void> addTransactionToGroup(String groupId, String transactionId) async {
    final db = await _db;
    await db.insert(
      'local_group_transactions',
      {
        'group_id': groupId,
        'transaction_id': transactionId,
        'created_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  @override
  Future<void> removeTransactionFromGroup(String groupId, String transactionId) async {
    final db = await _db;
    await db.delete(
      'local_group_transactions',
      where: 'group_id = ? AND transaction_id = ?',
      whereArgs: [groupId, transactionId],
    );
  }

  @override
  Future<List<String>> getGroupTransactionIds(String groupId) async {
    final db = await _db;
    final txRows = await db.query(
      'local_group_transactions',
      columns: ['transaction_id'],
      where: 'group_id = ?',
      whereArgs: [groupId],
    );
    return txRows.map((r) => r['transaction_id'] as String).toList();
  }
}
