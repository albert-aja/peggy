import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:uuid/uuid.dart';

import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_goal_repository.dart';
import 'package:peggy/data/datasources/local/local_pocket_repository.dart';
import 'package:peggy/data/models/goal.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/reclaimer_report.dart';
import 'package:peggy/data/models/subpocket.dart';
import 'package:peggy/data/models/transaction.dart' as model;
import 'package:peggy/domain/repositories/pocket_repository.dart';
import 'package:peggy/domain/services/goal_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';

/// Automated cleanup worker and self-healing data integrity service for envelope allocations.
///
/// Verifies that all subpocket envelopes and goal allocations reference valid,
/// active parent pockets. When parent pockets are deleted, auto-sweeps stranded funds
/// back into the primary account balance and re-anchors or cleans up dangling references,
/// preserving Peggy's strict zero-loss ledger invariant.
class OrphanReclaimerService {
  static final OrphanReclaimerService _instance =
      OrphanReclaimerService._internal();

  final IPocketRepository _pocketRepo;
  final IGoalRepository _goalRepo;
  final PocketService _pocketService;
  final GoalService _goalService;
  final TransactionService _txService;
  final AppDatabase _appDatabase;

  static const String _autoReclaimPrefKey = 'reclaimer_auto_sweep_enabled';
  static const String _preferredTargetPocketKey = 'reclaimer_preferred_target_pocket';

  final ValueNotifier<bool> isScanning = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isReclaiming = ValueNotifier<bool>(false);
  final ValueNotifier<ReclaimerScanReport> lastScanReport =
      ValueNotifier<ReclaimerScanReport>(ReclaimerScanReport.empty());

  factory OrphanReclaimerService({
    IPocketRepository? pocketRepo,
    IGoalRepository? goalRepo,
    PocketService? pocketService,
    GoalService? goalService,
    TransactionService? txService,
    AppDatabase? appDatabase,
  }) {
    if (pocketRepo != null ||
        goalRepo != null ||
        pocketService != null ||
        goalService != null ||
        txService != null ||
        appDatabase != null) {
      return OrphanReclaimerService._custom(
        pocketRepo ?? LocalPocketRepository(),
        goalRepo ?? LocalGoalRepository(),
        pocketService ?? PocketService(),
        goalService ?? GoalService(),
        txService ?? TransactionService(),
        appDatabase ?? AppDatabase(),
      );
    }
    return _instance;
  }

  OrphanReclaimerService._internal()
      : _pocketRepo = LocalPocketRepository(),
        _goalRepo = LocalGoalRepository(),
        _pocketService = PocketService(),
        _goalService = GoalService(),
        _txService = TransactionService(),
        _appDatabase = AppDatabase();

  OrphanReclaimerService._custom(
    this._pocketRepo,
    this._goalRepo,
    this._pocketService,
    this._goalService,
    this._txService,
    this._appDatabase,
  );

  /// Scans SQLite and in-memory caches to detect any subpockets or goals
  /// whose parent pocket ID no longer exists or is soft-deleted.
  Future<ReclaimerScanReport> scanOrphans({String userId = 'default_user'}) async {
    isScanning.value = true;
    try {
      if (_pocketService.getAll().isEmpty) {
        await _pocketService.initialize();
      }
      if (!_goalService.isInitialized) {
        await _goalService.initialize(userId: userId);
      }

      final activePockets = _pocketService.getAll();
      final activePocketIds = activePockets.map((p) => p.id).toSet();

      // 1. Scan SQLite and memory caches for subpockets
      final orphanSubpocketsList = <OrphanItem>[];
      final seenSubpocketIds = <String>{};

      // Query database for subpockets referencing invalid pockets
      final dbOrphanSubs =
          await _pocketRepo.getOrphanSubpockets(activePocketIds.toList());
      for (final s in dbOrphanSubs) {
        if (!seenSubpocketIds.contains(s.id)) {
          seenSubpocketIds.add(s.id);
          orphanSubpocketsList.add(
            OrphanItem(
              id: s.id,
              name: s.name,
              type: ReclaimedEntityType.subpocket,
              originalPocketId: s.pocketId,
              amount: s.balance,
              targetAmount: s.targetAmount,
              notes: 'Orphan subpocket (${s.type.name}) with parent id ${s.pocketId}',
            ),
          );
        }
      }

      // 2. Scan SQLite and GoalService for orphan goals
      final orphanGoalsList = <OrphanItem>[];
      final seenGoalIds = <String>{};

      final dbOrphanGoals =
          await _goalRepo.getOrphanGoals(activePocketIds.toList(), userId);
      for (final g in dbOrphanGoals) {
        if (!seenGoalIds.contains(g.id)) {
          seenGoalIds.add(g.id);
          orphanGoalsList.add(
            OrphanItem(
              id: g.id,
              name: g.title,
              type: ReclaimedEntityType.goalEnvelope,
              originalPocketId: g.pocketId ?? '',
              amount: g.allocatedAmount,
              targetAmount: g.targetAmount,
              notes: 'Goal envelope (${g.status.name}) referencing deleted pocket ${g.pocketId}',
            ),
          );
        }
      }

      // Also verify GoalService in-memory list
      for (final g in _goalService.goals) {
        if (g.pocketId != null &&
            g.pocketId!.isNotEmpty &&
            !activePocketIds.contains(g.pocketId) &&
            !seenGoalIds.contains(g.id)) {
          seenGoalIds.add(g.id);
          orphanGoalsList.add(
            OrphanItem(
              id: g.id,
              name: g.title,
              type: ReclaimedEntityType.goalEnvelope,
              originalPocketId: g.pocketId!,
              amount: g.allocatedAmount,
              targetAmount: g.targetAmount,
              notes: 'In-memory goal envelope referencing deleted pocket ${g.pocketId}',
            ),
          );
        }
      }

      final subpocketStranded = orphanSubpocketsList.fold<double>(
        0.0,
        (sum, item) => sum + (item.amount > 0 ? item.amount : 0.0),
      );

      final goalStranded = orphanGoalsList.fold<double>(
        0.0,
        (sum, item) => sum + (item.amount > 0 ? item.amount : 0.0),
      );

      final report = ReclaimerScanReport(
        timestamp: DateTime.now(),
        orphanSubpockets: orphanSubpocketsList,
        orphanGoals: orphanGoalsList,
        totalStrandedSubpocketFunds: subpocketStranded,
        totalStrandedGoalFunds: goalStranded,
        totalStrandedFunds: subpocketStranded + goalStranded,
      );

      lastScanReport.value = report;
      return report;
    } finally {
      isScanning.value = false;
    }
  }

  /// Automatically or manually executes a fund reclaim sweep:
  /// - Sweeps stranded subpocket cash into the designated main pocket.
  /// - Soft-deletes orphan subpockets from SQLite and cache.
  /// - Re-anchors orphan goals to the main pocket (or unbinds them) preserving allocations.
  /// - Records an audit event into [local_reclaimer_audit_logs].
  Future<ReclaimerExecutionReport> reclaimOrphans({
    String? targetPocketId,
    bool rebindGoals = true,
    String userId = 'default_user',
  }) async {
    isReclaiming.value = true;
    try {
      final scan = await scanOrphans(userId: userId);
      if (!scan.hasOrphans) {
        return ReclaimerExecutionReport(
          id: const Uuid().v4(),
          timestamp: DateTime.now(),
          reclaimedSubpocketsCount: 0,
          reclaimedGoalsCount: 0,
          totalFundsReclaimed: 0.0,
          destinationPocketId: targetPocketId ?? '',
          destinationPocketName: 'None (No Orphans)',
          items: const [],
        );
      }

      // 1. Resolve destination main pocket
      Pocket destinationPocket = await _resolveDestinationPocket(targetPocketId);

      double totalSwept = 0.0;
      final sweptItems = <OrphanItem>[];

      // 2. Reclaim Orphan Subpockets
      for (final orphanSub in scan.orphanSubpockets) {
        if (orphanSub.amount > 0) {
          totalSwept += orphanSub.amount;

          // Record a ledger audit entry for accounting visibility
          try {
            await _txService.addTransaction(
              model.Transaction(
                id: const Uuid().v4(),
                title: 'Reclaimed Funds: ${orphanSub.name}',
                amount: orphanSub.amount,
                type: model.TransactionType.income,
                category: 'adjustment',
                date: DateTime.now(),
                pocketId: int.tryParse(destinationPocket.id),
                description:
                    'Auto-swept from orphan subpocket "${orphanSub.name}" (ex-pocket ${orphanSub.originalPocketId}) to ${destinationPocket.name}',
              ),
            );
          } catch (_) {}
        }

        // Soft-delete in SQLite
        await _pocketRepo.deleteSubpocket(orphanSub.id);

        // Purge from cache and SharedPreferences
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove('local_cached_subpockets_v1_${orphanSub.originalPocketId}');
        } catch (_) {}

        sweptItems.add(orphanSub);
      }

      // 3. Reclaim / Re-anchor Orphan Goals
      for (final orphanGoal in scan.orphanGoals) {
        if (rebindGoals) {
          // Re-anchor the goal envelope to the destination pocket so its progress is saved
          final existingGoal = _goalService.goals.firstWhere(
            (g) => g.id == orphanGoal.id,
            orElse: () => Goal(
              id: orphanGoal.id,
              userId: userId,
              title: orphanGoal.name,
              targetAmount: orphanGoal.targetAmount,
              allocatedAmount: orphanGoal.amount,
            ),
          );

          final contribution = GoalContribution(
            id: const Uuid().v4(),
            goalId: orphanGoal.id,
            userId: userId,
            userName: 'System Reclaimer',
            amount: orphanGoal.amount,
            date: DateTime.now(),
            sourcePocketName: destinationPocket.name,
            note: 'Re-anchored from deleted pocket ${orphanGoal.originalPocketId}',
          );

          final updated = existingGoal.copyWith(
            pocketId: destinationPocket.id,
            contributions: [contribution, ...existingGoal.contributions],
            updatedAt: DateTime.now(),
          );

          await _goalRepo.saveGoal(updated, userId);
          await _goalService.updateGoal(updated);
        } else {
          // Unlink pocket and sweep funds to main cash
          if (orphanGoal.amount > 0) {
            totalSwept += orphanGoal.amount;
          }
          final existingGoal = _goalService.goals.firstWhere(
            (g) => g.id == orphanGoal.id,
            orElse: () => Goal(
              id: orphanGoal.id,
              userId: userId,
              title: orphanGoal.name,
              targetAmount: orphanGoal.targetAmount,
            ),
          );
          final updated = existingGoal.copyWith(
            pocketId: null,
            allocatedAmount: 0.0,
            status: GoalStatus.wishlist,
            updatedAt: DateTime.now(),
          );
          await _goalRepo.saveGoal(updated, userId);
          await _goalService.updateGoal(updated);
        }

        sweptItems.add(orphanGoal);
      }

      // 4. Atomically credit the swept cash into the destination pocket
      if (totalSwept > 0) {
        final updatedPocket =
            await _pocketService.adjustBalance(destinationPocket.id, totalSwept);
        if (updatedPocket != null) {
          destinationPocket = updatedPocket;
        }
      }

      // 5. Construct execution report and persist in SQLite audit log
      final executionReport = ReclaimerExecutionReport(
        id: const Uuid().v4(),
        timestamp: DateTime.now(),
        reclaimedSubpocketsCount: scan.orphanSubpockets.length,
        reclaimedGoalsCount: scan.orphanGoals.length,
        totalFundsReclaimed: totalSwept,
        destinationPocketId: destinationPocket.id,
        destinationPocketName: destinationPocket.name,
        items: sweptItems,
      );

      await _recordAuditLog(executionReport);

      // Re-scan to update status
      await scanOrphans(userId: userId);

      return executionReport;
    } finally {
      isReclaiming.value = false;
    }
  }

  /// Hook invoked whenever a pocket is deleted to immediately clean up its child envelopes.
  Future<void> autoReclaimOnPocketDeleted(
    String deletedPocketId, {
    String userId = 'default_user',
  }) async {
    final enabled = await isAutoReclaimEnabled();
    if (!enabled) return;

    // Purge subpocket cache for this pocket
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('local_cached_subpockets_v1_$deletedPocketId');
    } catch (_) {}

    // Run sweep
    await reclaimOrphans(userId: userId);
  }

  /// Startup self-healing probe running in the background.
  Future<ReclaimerExecutionReport?> autoScanAndReclaimOnStartup({
    String userId = 'default_user',
  }) async {
    final enabled = await isAutoReclaimEnabled();
    if (!enabled) return null;

    final scan = await scanOrphans(userId: userId);
    if (scan.hasOrphans) {
      return await reclaimOrphans(userId: userId);
    }
    return null;
  }

  /// Finds or creates a fallback primary pocket to hold reclaimed funds.
  Future<Pocket> _resolveDestinationPocket(String? explicitPocketId) async {
    final activePockets = _pocketService.getAll();

    // 1. Check explicit pocket ID
    if (explicitPocketId != null && explicitPocketId.isNotEmpty) {
      final match =
          activePockets.where((p) => p.id == explicitPocketId).firstOrNull;
      if (match != null) return match;
    }

    // 2. Check user preferred target pocket from settings
    final prefPocketId = await getPreferredTargetPocketId();
    if (prefPocketId != null && prefPocketId.isNotEmpty) {
      final match =
          activePockets.where((p) => p.id == prefPocketId).firstOrNull;
      if (match != null) return match;
    }

    // 3. Fallback: Main cash wallet or first active pocket
    final cashPocket = activePockets
        .where((p) => p.type == PocketType.cash || p.name.toLowerCase().contains('main'))
        .firstOrNull;
    if (cashPocket != null) return cashPocket;

    if (activePockets.isNotEmpty) {
      return activePockets.first;
    }

    // 4. Edge-case: Zero pockets exist; instantiate default 'Main Wallet'
    return await _pocketService.createPocket(
      name: 'Main Wallet',
      type: PocketType.cash,
      initialBalance: 0.0,
      currency: 'IDR',
    );
  }

  /// Persists a sweep execution record in SQLite
  Future<void> _recordAuditLog(ReclaimerExecutionReport report) async {
    try {
      final db = await _appDatabase.database;
      await db.insert(
        'local_reclaimer_audit_logs',
        report.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (_) {}
  }

  /// Retrieve previous reclaimer execution history
  Future<List<ReclaimerExecutionReport>> getAuditHistory({int limit = 30}) async {
    try {
      final db = await _appDatabase.database;
      final List<Map<String, dynamic>> maps = await db.query(
        'local_reclaimer_audit_logs',
        orderBy: 'timestamp DESC',
        limit: limit,
      );
      return maps.map((m) => ReclaimerExecutionReport.fromMap(m)).toList();
    } catch (_) {
      return [];
    }
  }

  /// Clear reclaimer audit logs
  Future<void> clearAuditHistory() async {
    try {
      final db = await _appDatabase.database;
      await db.delete('local_reclaimer_audit_logs');
    } catch (_) {}
  }

  /// Preference: whether auto-sweep is enabled
  Future<bool> isAutoReclaimEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_autoReclaimPrefKey) ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Toggle auto-sweep preference
  Future<void> setAutoReclaimEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_autoReclaimPrefKey, enabled);
    } catch (_) {}
  }

  /// Get preferred target pocket ID
  Future<String?> getPreferredTargetPocketId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_preferredTargetPocketKey);
    } catch (_) {
      return null;
    }
  }

  /// Set preferred target pocket ID
  Future<void> setPreferredTargetPocketId(String pocketId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_preferredTargetPocketKey, pocketId);
    } catch (_) {}
  }
}
