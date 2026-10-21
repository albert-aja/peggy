import 'package:sqflite/sqflite.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/support_ticket.dart';

abstract class ISupportTicketRepository {
  Future<List<SupportTicket>> getTickets(String userId, {TicketStatus? status});
  Future<SupportTicket?> getTicketById(String id, String userId);
  Future<void> saveTicket(SupportTicket ticket, String userId);
  Future<void> saveAllTickets(List<SupportTicket> tickets, String userId);
  Future<void> deleteTicket(String id, String userId);
}

class LocalSupportTicketRepository implements ISupportTicketRepository {
  final AppDatabase _appDatabase;

  LocalSupportTicketRepository({AppDatabase? appDatabase})
      : _appDatabase = appDatabase ?? AppDatabase();

  Future<Database> get _db => _appDatabase.database;

  @override
  Future<List<SupportTicket>> getTickets(String userId, {TicketStatus? status}) async {
    final db = await _db;
    String where = 'user_id = ?';
    List<dynamic> whereArgs = [userId];

    if (status != null) {
      where += ' AND status = ?';
      whereArgs.add(status.toDbString());
    }

    final List<Map<String, dynamic>> maps = await db.query(
      'local_support_tickets',
      where: where,
      whereArgs: whereArgs,
      orderBy: 'updated_at DESC',
    );
    return maps.map((m) => SupportTicket.fromMap(m)).toList();
  }

  @override
  Future<SupportTicket?> getTicketById(String id, String userId) async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'local_support_tickets',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return SupportTicket.fromMap(maps.first);
  }

  @override
  Future<void> saveTicket(SupportTicket ticket, String userId) async {
    final db = await _db;
    final map = ticket.toMap();
    map['user_id'] = userId;
    await db.insert(
      'local_support_tickets',
      map,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> saveAllTickets(List<SupportTicket> tickets, String userId) async {
    final db = await _db;
    await db.transaction((txn) async {
      for (final ticket in tickets) {
        final map = ticket.toMap();
        map['user_id'] = userId;
        await txn.insert(
          'local_support_tickets',
          map,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  @override
  Future<void> deleteTicket(String id, String userId) async {
    final db = await _db;
    await db.delete(
      'local_support_tickets',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
  }
}
