import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/sync_outbox_item.dart';
import 'package:peggy/data/models/transaction_audit_entry.dart';
import 'package:peggy/data/models/transaction_category_split.dart';

/// Abstract contract for transaction storage, outbox queuing, and synchronization.
abstract class ITransactionRepository {
  /// Atomically writes note-only edits, their audit entries and sync operations.
  Future<void> updateNotesBatch(
    List<Transaction> originals,
    List<Transaction> updates,
    List<SyncOutboxItem> outbox,
    List<TransactionAuditEntry> audit,
  );

  /// Retrieve transactions for a user with optional limit and offset pagination
  Future<List<Transaction>> getTransactions(
    String userId, {
    bool includeVoided = true,
    int? limit,
    int? offset,
  });

  /// Count total transactions stored in local database
  Future<int> getTransactionCount(String userId, {bool includeVoided = true});

  /// Retrieve a single transaction by ID and user
  Future<Transaction?> getById(String id, String userId);

  /// Atomically persist a transaction and its outbox sync record
  Future<void> saveTransactionWithOutbox(
    Transaction transaction,
    SyncOutboxItem outboxItem, {
    TransactionAuditEntry? auditEntry,
  });

  /// Atomically update a transaction and append an UPDATE outbox item
  Future<void> updateTransactionWithOutbox(
    Transaction transaction,
    SyncOutboxItem outboxItem, {
    TransactionAuditEntry? auditEntry,
  });

  /// Atomically soft-delete a transaction and append a DELETE outbox item
  Future<void> deleteTransactionWithOutbox(
    String id,
    String userId,
    SyncOutboxItem outboxItem, {
    TransactionAuditEntry? auditEntry,
  });

  /// Atomically mark a transaction as voided, reversing balance impact and recording audit
  Future<void> voidTransactionWithOutbox(
    String id,
    String userId,
    String reason,
    SyncOutboxItem outboxItem, {
    TransactionAuditEntry? auditEntry,
  });

  /// Atomically restore a voided/deleted transaction, restoring balance impact and recording audit
  Future<void> restoreTransactionWithOutbox(
    String id,
    String userId,
    String reason,
    SyncOutboxItem outboxItem, {
    TransactionAuditEntry? auditEntry,
  });

  /// Save an audit entry to local persistence
  Future<void> saveAuditEntry(TransactionAuditEntry entry);

  /// Retrieve the audit lifecycle history for a specific transaction
  Future<List<TransactionAuditEntry>> getAuditHistory(String transactionId);

  /// Retrieve all audit logs for a user
  Future<List<TransactionAuditEntry>> getAllAuditLogs(String userId);

  /// Bulk insert or update transactions synced from remote server
  Future<void> saveServerTransactions(List<Transaction> transactions);

  /// Retrieve pending outbox operations for offline synchronization
  Future<List<SyncOutboxItem>> getPendingOutbox(String userId, {int limit = 50});

  /// Mark outbox items as in-flight / processing
  Future<void> markOutboxProcessing(List<String> operationIds);

  /// Mark outbox operation as successfully processed
  Future<void> markOutboxProcessed(
    String operationId, {
    required String entityId,
    required int serverVersion,
  });

  /// Mark outbox operation as failed with retry increment
  Future<void> markOutboxFailed(String operationId, String error);

  /// Release and mark a batch of operations as failed
  Future<void> markOutboxFailedBatch(List<String> operationIds, String error);

  /// Mark transaction in conflict status
  Future<void> markTransactionConflict(String entityId, int serverVersion);

  /// Count pending outbox records
  Future<int> getPendingCount(String userId);

  /// Clear all local transaction data for a user
  Future<void> clearAll(String userId);

  /// Retrieve category splits for a specific transaction
  Future<List<TransactionCategorySplit>> getSplitsForTransaction(String transactionId);

  /// Save or replace category splits for a specific transaction
  Future<void> saveSplits(String transactionId, List<TransactionCategorySplit> splits);
}
