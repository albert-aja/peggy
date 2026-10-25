import 'package:sqflite/sqflite.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/domain/models/receipt_attestation.dart';

abstract class IReceiptAttestationRepository {
  Future<void> saveAttestation(ReceiptAttestation attestation);
  Future<ReceiptAttestation?> getByReceiptId(String receiptId);
  Future<List<ReceiptAttestation>> getByTransactionId(String transactionId);
  Future<List<ReceiptAttestation>> getAllForUser(String userId);
  Future<void> deleteAttestation(String receiptId);
  Future<int> getAttestationCount(String userId);
}

class LocalReceiptAttestationRepository implements IReceiptAttestationRepository {
  final AppDatabase _appDatabase;

  LocalReceiptAttestationRepository({AppDatabase? appDatabase})
      : _appDatabase = appDatabase ?? AppDatabase();

  Future<Database> get _db => _appDatabase.database;

  @override
  Future<void> saveAttestation(ReceiptAttestation attestation) async {
    final db = await _db;
    await db.insert(
      'local_receipt_attestations',
      attestation.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<ReceiptAttestation?> getByReceiptId(String receiptId) async {
    final db = await _db;
    final maps = await db.query(
      'local_receipt_attestations',
      where: 'receipt_id = ?',
      whereArgs: [receiptId],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return ReceiptAttestation.fromMap(maps.first);
  }

  @override
  Future<List<ReceiptAttestation>> getByTransactionId(String transactionId) async {
    final db = await _db;
    final maps = await db.query(
      'local_receipt_attestations',
      where: 'transaction_id = ?',
      whereArgs: [transactionId],
      orderBy: 'created_at DESC',
    );
    return maps.map((m) => ReceiptAttestation.fromMap(m)).toList();
  }

  @override
  Future<List<ReceiptAttestation>> getAllForUser(String userId) async {
    final db = await _db;
    final maps = await db.query(
      'local_receipt_attestations',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
    return maps.map((m) => ReceiptAttestation.fromMap(m)).toList();
  }

  @override
  Future<void> deleteAttestation(String receiptId) async {
    final db = await _db;
    await db.delete(
      'local_receipt_attestations',
      where: 'receipt_id = ?',
      whereArgs: [receiptId],
    );
  }

  @override
  Future<int> getAttestationCount(String userId) async {
    final db = await _db;
    final res = await db.rawQuery(
      'SELECT COUNT(*) as count FROM local_receipt_attestations WHERE user_id = ?',
      [userId],
    );
    if (res.isEmpty) return 0;
    return Sqflite.firstIntValue(res) ?? 0;
  }
}
