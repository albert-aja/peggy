import 'package:sqflite/sqflite.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/bill_split.dart';

abstract class IBillSplitRepository {
  Future<List<BillSplitSession>> getSessions(String userId);
  Future<BillSplitSession?> getSessionById(String id);
  Future<void> saveSession(BillSplitSession session);
  Future<void> deleteSession(String id);
  Future<void> updateDebtSettlementStatus(
    String sessionId,
    String debtId,
    bool isSettled,
  );
}

/// SQLite persistence implementation for Bill Split Sessions
class LocalBillSplitRepository implements IBillSplitRepository {
  final AppDatabase _appDatabase;

  LocalBillSplitRepository({AppDatabase? appDatabase})
      : _appDatabase = appDatabase ?? AppDatabase();

  Future<Database> get _db => _appDatabase.database;

  @override
  Future<List<BillSplitSession>> getSessions(String userId) async {
    final db = await _db;
    final rows = await db.query(
      'local_bill_splits',
      where: 'user_id = ? AND is_archived = 0',
      whereArgs: [userId],
      orderBy: 'date DESC, created_at DESC',
    );

    return rows.map((r) => BillSplitSession.fromMap(r)).toList();
  }

  @override
  Future<BillSplitSession?> getSessionById(String id) async {
    final db = await _db;
    final rows = await db.query(
      'local_bill_splits',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return BillSplitSession.fromMap(rows.first);
  }

  @override
  Future<void> saveSession(BillSplitSession session) async {
    final db = await _db;
    await db.insert(
      'local_bill_splits',
      session.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteSession(String id) async {
    final db = await _db;
    await db.delete(
      'local_bill_splits',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> updateDebtSettlementStatus(
    String sessionId,
    String debtId,
    bool isSettled,
  ) async {
    final session = await getSessionById(sessionId);
    if (session == null) return;

    final updatedDebts = session.settlementDebts.map((d) {
      if (d.id == debtId) {
        return d.copyWith(
          isSettled: isSettled,
          settledAt: isSettled ? DateTime.now() : null,
        );
      }
      return d;
    }).toList();

    // Check if debtor participant should also be marked as settled
    final targetDebt = session.settlementDebts.firstWhere(
      (d) => d.id == debtId,
      orElse: () => session.settlementDebts.first,
    );

    final updatedParticipants = session.participants.map((p) {
      if (p.id == targetDebt.fromParticipantId) {
        // If all debts for this participant are settled, mark participant settled
        final remainingUnsettled = updatedDebts.where(
          (d) => d.fromParticipantId == p.id && !d.isSettled,
        );
        return p.copyWith(
          isSettled: remainingUnsettled.isEmpty,
          settledAt: remainingUnsettled.isEmpty ? DateTime.now() : null,
        );
      }
      return p;
    }).toList();

    final updated = session.copyWith(
      settlementDebts: updatedDebts,
      participants: updatedParticipants,
      updatedAt: DateTime.now(),
    );

    await saveSession(updated);
  }
}
