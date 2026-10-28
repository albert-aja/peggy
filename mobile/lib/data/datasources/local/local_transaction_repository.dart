import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/sync_outbox_item.dart';
import 'package:peggy/data/models/sync_conflict_item.dart';
import 'package:peggy/data/models/transaction_audit_entry.dart';
import 'package:peggy/data/models/transaction_category_split.dart';
import 'package:peggy/domain/repositories/transaction_repository.dart';
import 'package:peggy/domain/services/entry_preference_memory.dart';

class LocalTransactionRepository implements ITransactionRepository {
  final AppDatabase _appDatabase;

  LocalTransactionRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase();

  Future<Database> get _db => _appDatabase.database;

  @override
  Future<void> updateNotesBatch(
    List<Transaction> originals,
    List<Transaction> updates,
    List<SyncOutboxItem> outbox,
    List<TransactionAuditEntry> audit,
  ) async {
    final db = await _db;
    await db.transaction((txn) async {
      for (var i = 0; i < originals.length; i++) {
        final original = originals[i];
        final rows = await txn.query('local_transactions',
          columns: ['version'], where: 'id = ? AND user_id = ? AND is_deleted = 0',
          whereArgs: [original.id, original.userId]);
        if (rows.isEmpty || rows.single['version'] != original.version) {
          throw StateError('Transaction changed. Reload tags before editing.');
        }
        final currentSplits = await txn.query('local_transaction_splits',
          where: 'transaction_id = ?', whereArgs: [original.id]);
        final expected = {for (final split in original.splits ?? <TransactionCategorySplit>[])
          split.id: split.note};
        if (currentSplits.length != expected.length ||
            currentSplits.any((row) => !expected.containsKey(row['id']) ||
              expected[row['id']] != row['note'])) {
          throw StateError('Split notes changed. Reload tags before editing.');
        }
      }
      for (var i = 0; i < updates.length; i++) {
        final tx = updates[i];
        await txn.update('local_transactions', tx.toMap(),
          where: 'id = ? AND user_id = ?', whereArgs: [tx.id, tx.userId]);
        for (final split in tx.splits ?? <TransactionCategorySplit>[]) {
          await txn.update('local_transaction_splits', {'note': split.note},
            where: 'id = ? AND transaction_id = ?', whereArgs: [split.id, tx.id]);
        }
        await EntryPreferenceMemory.reconcile(txn, tx);
        await txn.insert('sync_outbox', outbox[i].toMap());
        await txn.insert('local_transaction_audit_logs', audit[i].toMap());
      }
    });
  }

  /// Retrieve transactions for a user with optional limit and offset pagination
  @override
  Future<List<Transaction>> getTransactions(
    String userId, {
    bool includeVoided = true,
    int? limit,
    int? offset,
  }) async {
    final db = await _db;
    final whereClause = includeVoided
        ? 'user_id = ? AND is_deleted = 0'
        : 'user_id = ? AND is_deleted = 0 AND status != ?';
    final whereArgs = includeVoided ? [userId] : [userId, 'voided'];

    final List<Map<String, dynamic>> maps = await db.query(
      'local_transactions',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'date DESC',
      limit: limit,
      offset: offset,
    );
    return maps.map((m) => Transaction.fromMap(m)).toList();
  }

  /// Total count of non-deleted transactions for a user
  @override
  Future<int> getTransactionCount(
    String userId, {
    bool includeVoided = true,
  }) async {
    final db = await _db;
    final whereClause = includeVoided
        ? 'user_id = ? AND is_deleted = 0'
        : 'user_id = ? AND is_deleted = 0 AND status != ?';
    final whereArgs = includeVoided ? [userId] : [userId, 'voided'];

    final result = await db.rawQuery(
      'SELECT COUNT(*) as cnt FROM local_transactions WHERE $whereClause',
      whereArgs,
    );
    if (result.isEmpty) return 0;
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Retrieve a transaction by ID
  @override
  Future<Transaction?> getById(String id, String userId) async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'local_transactions',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Transaction.fromMap(maps.first);
  }

  /// Atomically write a new transaction and its outbox sync record
  @override
  Future<void> saveTransactionWithOutbox(
    Transaction transaction,
    SyncOutboxItem outboxItem, {
    TransactionAuditEntry? auditEntry,
  }) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.insert(
        'local_transactions',
        transaction.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await EntryPreferenceMemory.reconcile(txn, transaction);
      await txn.insert(
        'sync_outbox',
        outboxItem.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (auditEntry != null) {
        await txn.insert(
          'local_transaction_audit_logs',
          auditEntry.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      if (transaction.isSplit) {
        for (final split in transaction.splits!) {
          await txn.insert(
            'local_transaction_splits',
            split.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }

  /// Atomically update an existing transaction and append an UPDATE outbox item
  @override
  Future<void> updateTransactionWithOutbox(
    Transaction transaction,
    SyncOutboxItem outboxItem, {
    TransactionAuditEntry? auditEntry,
  }) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.update(
        'local_transactions',
        transaction.toMap(),
        where: 'id = ? AND user_id = ?',
        whereArgs: [transaction.id, transaction.userId],
      );
      await EntryPreferenceMemory.reconcile(txn, transaction);
      await txn.insert(
        'sync_outbox',
        outboxItem.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (auditEntry != null) {
        await txn.insert(
          'local_transaction_audit_logs',
          auditEntry.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      if (transaction.splits != null) {
        await txn.delete(
          'local_transaction_splits',
          where: 'transaction_id = ?',
          whereArgs: [transaction.id],
        );
        for (final split in transaction.splits!) {
          await txn.insert(
            'local_transaction_splits',
            split.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }

  /// Atomically soft-delete a transaction and append a DELETE outbox item
  @override
  Future<void> deleteTransactionWithOutbox(
    String id,
    String userId,
    SyncOutboxItem outboxItem, {
    TransactionAuditEntry? auditEntry,
  }) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete(
        'local_preference_evidence',
        where: 'profile = ? AND transaction_id = ?',
        whereArgs: [userId == 'guest_user' ? 'local' : 'user:$userId', id],
      );
      await txn.update(
        'local_transactions',
        {
          'is_deleted': 1,
          'status': 'deleted',
          'sync_status': SyncStatus.pending.name,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ? AND user_id = ?',
        whereArgs: [id, userId],
      );
      await txn.insert(
        'sync_outbox',
        outboxItem.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (auditEntry != null) {
        await txn.insert(
          'local_transaction_audit_logs',
          auditEntry.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  /// Atomically mark a transaction as voided, reversing balance impact and recording audit
  @override
  Future<void> voidTransactionWithOutbox(
    String id,
    String userId,
    String reason,
    SyncOutboxItem outboxItem, {
    TransactionAuditEntry? auditEntry,
  }) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.update(
        'local_transactions',
        {
          'status': 'voided',
          'is_deleted': 1,
          'correction_reason': reason,
          'sync_status': SyncStatus.pending.name,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ? AND user_id = ?',
        whereArgs: [id, userId],
      );
      await txn.insert(
        'sync_outbox',
        outboxItem.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (auditEntry != null) {
        await txn.insert(
          'local_transaction_audit_logs',
          auditEntry.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  /// Atomically restore a voided/deleted transaction, restoring balance impact and recording audit
  @override
  Future<void> restoreTransactionWithOutbox(
    String id,
    String userId,
    String reason,
    SyncOutboxItem outboxItem, {
    TransactionAuditEntry? auditEntry,
  }) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.update(
        'local_transactions',
        {
          'status': 'completed',
          'is_deleted': 0,
          'correction_reason': reason,
          'sync_status': SyncStatus.pending.name,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ? AND user_id = ?',
        whereArgs: [id, userId],
      );
      await txn.insert(
        'sync_outbox',
        outboxItem.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (auditEntry != null) {
        await txn.insert(
          'local_transaction_audit_logs',
          auditEntry.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  /// Save an audit entry to local persistence
  @override
  Future<void> saveAuditEntry(TransactionAuditEntry entry) async {
    final db = await _db;
    await db.insert(
      'local_transaction_audit_logs',
      entry.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Retrieve the audit lifecycle history for a specific transaction
  @override
  Future<List<TransactionAuditEntry>> getAuditHistory(
    String transactionId,
  ) async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'local_transaction_audit_logs',
      where: 'transaction_id = ?',
      whereArgs: [transactionId],
      orderBy: 'created_at ASC',
    );
    return maps.map((m) => TransactionAuditEntry.fromMap(m)).toList();
  }

  /// Retrieve all audit logs for a user
  @override
  Future<List<TransactionAuditEntry>> getAllAuditLogs(String userId) async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'local_transaction_audit_logs',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
    return maps.map((m) => TransactionAuditEntry.fromMap(m)).toList();
  }

  /// Bulk insert or update transactions synced from server
  Future<void> saveServerTransactions(List<Transaction> transactions) async {
    if (transactions.isEmpty) return;
    final db = await _db;
    await db.transaction((txn) async {
      for (final tx in transactions) {
        await txn.insert(
          'local_transactions',
          tx.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await EntryPreferenceMemory.reconcile(txn, tx);
        if (tx.isSplit) {
          for (final split in tx.splits!) {
            await txn.insert(
              'local_transaction_splits',
              split.toMap(),
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }
      }
    });
  }

  /// Retrieve pending outbox operations for a user
  Future<List<SyncOutboxItem>> getPendingOutbox(
    String userId, {
    int limit = 50,
  }) async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'sync_outbox',
      where: 'user_id = ? AND status != ?',
      whereArgs: [userId, 'PROCESSING'],
      orderBy: 'created_at ASC',
      limit: limit,
    );
    return maps.map((m) => SyncOutboxItem.fromMap(m)).toList();
  }

  /// Mark outbox operation as currently processing
  Future<void> markOutboxProcessing(List<String> operationIds) async {
    if (operationIds.isEmpty) return;
    final db = await _db;
    final placeholders = List.filled(operationIds.length, '?').join(',');
    await db.rawUpdate(
      'UPDATE sync_outbox SET status = ? WHERE operation_id IN ($placeholders)',
      ['PROCESSING', ...operationIds],
    );
  }

  /// Mark operation as successfully processed on backend
  Future<void> markOutboxProcessed(
    String operationId, {
    required String entityId,
    required int serverVersion,
  }) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete(
        'sync_outbox',
        where: 'operation_id = ?',
        whereArgs: [operationId],
      );
      await txn.update(
        'local_transactions',
        {
          'sync_status': SyncStatus.synced.name,
          'version': serverVersion,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [entityId],
      );
    });
  }

  /// Mark operation as failed with an error message
  Future<void> markOutboxFailed(String operationId, String error) async {
    final db = await _db;
    await db.rawUpdate(
      '''
      UPDATE sync_outbox 
      SET status = ?, retry_count = retry_count + 1, last_attempt_at = ?, last_error = ? 
      WHERE operation_id = ?
      ''',
      ['FAILED', DateTime.now().toIso8601String(), error, operationId],
    );
  }

  /// Mark batch of operations as failed with an error message (releasing PROCESSING lock)
  Future<void> markOutboxFailedBatch(
    List<String> operationIds,
    String error,
  ) async {
    if (operationIds.isEmpty) return;
    final db = await _db;
    final placeholders = List.filled(operationIds.length, '?').join(',');
    await db.rawUpdate(
      '''
      UPDATE sync_outbox 
      SET status = ?, retry_count = retry_count + 1, last_attempt_at = ?, last_error = ? 
      WHERE operation_id IN ($placeholders)
      ''',
      ['FAILED', DateTime.now().toIso8601String(), error, ...operationIds],
    );
  }

  /// Update transaction version and status on conflict
  Future<void> markTransactionConflict(
    String entityId,
    int serverVersion,
  ) async {
    final db = await _db;
    await db.update(
      'local_transactions',
      {
        'sync_status': SyncStatus.failed.name,
        'version': serverVersion,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [entityId],
    );
  }

  /// Get count of pending outbox items for a user
  Future<int> getPendingCount(String userId) async {
    final db = await _db;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as cnt FROM sync_outbox WHERE user_id = ?',
      [userId],
    );
    if (result.isEmpty) return 0;
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Clear all local data for a specific user (used on account sign-out/switch)
  Future<void> clearAll(String userId) async {
    final db = await _db;
    await db.delete(
      'local_transactions',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    await db.delete('sync_outbox', where: 'user_id = ?', whereArgs: [userId]);
    await db.delete('sync_conflicts');
  }

  /// Persist or update a detected conflict
  Future<void> saveConflict(SyncConflictItem conflict) async {
    final db = await _db;
    await db.insert(
      'sync_conflicts',
      conflict.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Retrieve all unresolved conflicts
  Future<List<SyncConflictItem>> getUnresolvedConflicts() async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'sync_conflicts',
      where: 'status = ?',
      whereArgs: ['UNRESOLVED'],
      orderBy: 'created_at DESC',
    );
    return maps.map((m) => SyncConflictItem.fromMap(m)).toList();
  }

  /// Get count of unresolved conflicts
  Future<int> getConflictCount() async {
    final db = await _db;
    final result = await db.rawQuery(
      "SELECT COUNT(*) as cnt FROM sync_conflicts WHERE status = 'UNRESOLVED'",
    );
    if (result.isEmpty) return 0;
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Mark conflict as resolved
  Future<void> markConflictResolved(
    String conflictId,
    String resolutionType,
  ) async {
    final db = await _db;
    await db.update(
      'sync_conflicts',
      {
        'status': 'RESOLVED',
        'resolution_type': resolutionType,
        'resolved_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [conflictId],
    );
  }

  /// Release outbox item from PROCESSING lock back to PENDING on conflict or failure
  Future<void> releaseOutboxProcessing(
    String operationId, {
    String? status,
    String? error,
  }) async {
    final db = await _db;
    await db.rawUpdate(
      'UPDATE sync_outbox SET status = ?, last_error = ? WHERE operation_id = ?',
      [status ?? 'PENDING', error, operationId],
    );
  }

  /// Remove resolved conflict record
  Future<void> deleteConflict(String conflictId) async {
    final db = await _db;
    await db.delete('sync_conflicts', where: 'id = ?', whereArgs: [conflictId]);
  }

  /// Retrieve category splits for a specific transaction
  @override
  Future<List<TransactionCategorySplit>> getSplitsForTransaction(
    String transactionId,
  ) async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'local_transaction_splits',
      where: 'transaction_id = ?',
      whereArgs: [transactionId],
      orderBy: 'amount DESC',
    );
    return maps.map((m) => TransactionCategorySplit.fromMap(m)).toList();
  }

  /// Save or replace category splits for a specific transaction
  @override
  Future<void> saveSplits(
    String transactionId,
    List<TransactionCategorySplit> splits,
  ) async {
    final db = await _db;
    await db.transaction((txn) async {
      if (splits.isNotEmpty) {
        await txn.delete(
          'local_preference_evidence',
          where: 'transaction_id = ?',
          whereArgs: [transactionId],
        );
      }
      await txn.delete(
        'local_transaction_splits',
        where: 'transaction_id = ?',
        whereArgs: [transactionId],
      );
      for (final split in splits) {
        await txn.insert(
          'local_transaction_splits',
          split.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }
}
