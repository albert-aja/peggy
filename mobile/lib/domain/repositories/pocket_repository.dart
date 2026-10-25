import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/subpocket.dart';
import 'package:peggy/data/models/sync_outbox_item.dart';

/// Abstract contract for pocket and subpocket persistence and synchronization.
abstract class IPocketRepository {
  /// Retrieve all active pockets for a user
  Future<List<Pocket>> getPockets(String userId);

  /// Retrieve a single pocket by ID
  Future<Pocket?> getPocketById(String id, String userId);

  /// Save all pockets (e.g. from server sync)
  Future<void> saveAllPockets(List<Pocket> pockets, String userId);

  /// Atomically save a new pocket with its outbox record
  Future<void> savePocketWithOutbox(
    Pocket pocket,
    String userId,
    SyncOutboxItem outboxItem,
  );

  /// Atomically update an existing pocket with its outbox record
  Future<void> updatePocketWithOutbox(
    Pocket pocket,
    String userId,
    SyncOutboxItem outboxItem,
  );

  /// Atomically soft-delete a pocket with its outbox record
  Future<void> deletePocketWithOutbox(
    String id,
    String userId,
    SyncOutboxItem? outboxItem,
  );

  // Subpocket operations
  Future<List<Subpocket>> getSubpockets(String pocketId);
  Future<void> saveSubpocket(Subpocket subpocket);
  Future<void> saveAllSubpockets(List<Subpocket> subpockets, String pocketId);
  Future<void> updateSubpocket(Subpocket subpocket);
  Future<void> deleteSubpocket(String id);

  // Reclaimer & Global Subpocket operations
  Future<List<Subpocket>> getAllSubpockets() async => [];
  Future<List<Subpocket>> getOrphanSubpockets(List<String> validPocketIds) async => [];
  Future<void> deleteSubpockets(List<String> ids) async {}
  Future<void> deletePocket(String id, String userId) async {}
}
