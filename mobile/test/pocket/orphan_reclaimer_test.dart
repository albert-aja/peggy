import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_goal_repository.dart';
import 'package:peggy/data/datasources/local/local_pocket_repository.dart';
import 'package:peggy/data/models/goal.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/subpocket.dart';
import 'package:peggy/domain/services/goal_service.dart';
import 'package:peggy/domain/services/orphan_reclaimer_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('OrphanReclaimerService Unit & Integrity Tests', () {
    late AppDatabase appDatabase;
    late LocalPocketRepository pocketRepo;
    late LocalGoalRepository goalRepo;
    late PocketService pocketService;
    late GoalService goalService;
    late TransactionService txService;
    late OrphanReclaimerService reclaimerService;

    const String testUserId = 'default_user';

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      appDatabase = AppDatabase();
      await appDatabase.initInMemory();

      pocketRepo = LocalPocketRepository(appDatabase: appDatabase);
      goalRepo = LocalGoalRepository(appDatabase: appDatabase);
      pocketService = PocketService(repository: pocketRepo);
      goalService = GoalService(localRepo: goalRepo, pocketService: pocketService);
      txService = TransactionService(pocketService: pocketService);

      reclaimerService = OrphanReclaimerService(
        pocketRepo: pocketRepo,
        goalRepo: goalRepo,
        pocketService: pocketService,
        goalService: goalService,
        txService: txService,
        appDatabase: appDatabase,
      );
      pocketService.setReclaimerService(reclaimerService);

      // Pre-populate with 2 active pockets
      await pocketRepo.saveAllPockets([
        const Pocket(
          id: 'pocket_main',
          name: 'Main Wallet',
          type: PocketType.cash,
          balance: 1000000.0,
          currency: 'IDR',
        ),
        const Pocket(
          id: 'pocket_bank',
          name: 'BCA Account',
          type: PocketType.bank,
          balance: 5000000.0,
          currency: 'IDR',
        ),
      ], testUserId);

      await pocketService.initialize();
      await goalService.initialize(userId: testUserId);
    });

    tearDown(() async {
      await appDatabase.close();
    });

    test('Clean scan reports zero orphans when all parent pockets are active', () async {
      // Create subpockets pointing to valid active pockets
      await pocketRepo.saveSubpocket(
        const Subpocket(
          id: 'sub_1',
          pocketId: 'pocket_main',
          name: 'Groceries Envelope',
          balance: 300000.0,
          targetAmount: 500000.0,
        ),
      );
      await pocketRepo.saveSubpocket(
        const Subpocket(
          id: 'sub_2',
          pocketId: 'pocket_bank',
          name: 'Wifi Bill Reservation',
          balance: 450000.0,
          targetAmount: 450000.0,
          type: SubpocketType.bill,
        ),
      );

      // Create goal pointing to valid active pocket
      await goalRepo.saveGoal(
        Goal(
          id: 'goal_1',
          userId: testUserId,
          title: 'Emergency Fund Goal',
          targetAmount: 10000000.0,
          allocatedAmount: 2000000.0,
          pocketId: 'pocket_bank',
          status: GoalStatus.inProgress,
        ),
        testUserId,
      );

      final report = await reclaimerService.scanOrphans(userId: testUserId);

      expect(report.hasOrphans, isFalse);
      expect(report.orphanSubpockets, isEmpty);
      expect(report.orphanGoals, isEmpty);
      expect(report.totalStrandedFunds, 0.0);
    });

    test('Detects orphaned subpockets and goal envelopes referencing missing pockets', () async {
      // 1. Insert subpocket referencing non-existent pocket 'deleted_pocket_99'
      await pocketRepo.saveSubpocket(
        const Subpocket(
          id: 'orphan_sub_1',
          pocketId: 'deleted_pocket_99',
          name: 'Stranded Vacation Envelope',
          balance: 750000.0,
          targetAmount: 2000000.0,
        ),
      );

      // 2. Insert goal referencing non-existent pocket 'deleted_pocket_88'
      await goalRepo.saveGoal(
        Goal(
          id: 'orphan_goal_1',
          userId: testUserId,
          title: 'Stranded Camera Wishlist',
          targetAmount: 5000000.0,
          allocatedAmount: 1250000.0,
          pocketId: 'deleted_pocket_88',
          status: GoalStatus.inProgress,
        ),
        testUserId,
      );

      final report = await reclaimerService.scanOrphans(userId: testUserId);

      expect(report.hasOrphans, isTrue);
      expect(report.orphanSubpockets.length, 1);
      expect(report.orphanSubpockets.first.id, 'orphan_sub_1');
      expect(report.orphanSubpockets.first.amount, 750000.0);

      expect(report.orphanGoals.length, 1);
      expect(report.orphanGoals.first.id, 'orphan_goal_1');
      expect(report.orphanGoals.first.amount, 1250000.0);

      expect(report.totalStrandedSubpocketFunds, 750000.0);
      expect(report.totalStrandedGoalFunds, 1250000.0);
      expect(report.totalStrandedFunds, 2000000.0);
    });

    test('Executes fund sweep: credits main pocket, soft-deletes orphan subpockets, re-anchors goals', () async {
      // Create orphan subpocket with stranded Rp 500.000
      await pocketRepo.saveSubpocket(
        const Subpocket(
          id: 'sub_orphan_sweep',
          pocketId: 'ghost_pocket',
          name: 'Forgotten Coffee Budget',
          balance: 500000.0,
          targetAmount: 500000.0,
        ),
      );

      // Create orphan goal with stranded Rp 1.500.000
      await goalRepo.saveGoal(
        Goal(
          id: 'goal_orphan_sweep',
          userId: testUserId,
          title: 'New Laptop Goal',
          targetAmount: 15000000.0,
          allocatedAmount: 1500000.0,
          pocketId: 'ghost_pocket',
          status: GoalStatus.inProgress,
        ),
        testUserId,
      );

      final initialMainPocket = pocketService.getPocketById('pocket_main')!;
      final initialBalance = initialMainPocket.balance;

      // Reclaim orphans into 'pocket_main'
      final execution = await reclaimerService.reclaimOrphans(
        targetPocketId: 'pocket_main',
        rebindGoals: true,
        userId: testUserId,
      );

      expect(execution.reclaimedSubpocketsCount, 1);
      expect(execution.reclaimedGoalsCount, 1);
      expect(execution.totalFundsReclaimed, 500000.0); // Subpocket funds swept to cash balance
      expect(execution.destinationPocketId, 'pocket_main');

      // Verify Main Wallet balance increased by Rp 500.000
      final updatedMain = pocketService.getPocketById('pocket_main')!;
      expect(updatedMain.balance, initialBalance + 500000.0);

      // Verify subpocket is soft-deleted
      final remainingSubs = await pocketRepo.getOrphanSubpockets(['pocket_main', 'pocket_bank']);
      expect(remainingSubs, isEmpty);

      // Verify goal is re-anchored to 'pocket_main'
      final updatedGoal = await goalRepo.getGoalById('goal_orphan_sweep', testUserId);
      expect(updatedGoal, isNotNull);
      expect(updatedGoal!.pocketId, 'pocket_main');
      expect(updatedGoal.allocatedAmount, 1500000.0);
      expect(updatedGoal.contributions.isNotEmpty, isTrue);
      expect(updatedGoal.contributions.first.note, contains('Re-anchored from deleted pocket'));

      // Verify post-sweep scan is 100% clean
      final postScan = await reclaimerService.scanOrphans(userId: testUserId);
      expect(postScan.hasOrphans, isFalse);
    });

    test('Audit history persists execution reports in local SQLite table', () async {
      await pocketRepo.saveSubpocket(
        const Subpocket(
          id: 'sub_audit_test',
          pocketId: 'deleted_source_pocket',
          name: 'Concert Tickets',
          balance: 250000.0,
          targetAmount: 500000.0,
        ),
      );

      await reclaimerService.reclaimOrphans(
        targetPocketId: 'pocket_main',
        userId: testUserId,
      );

      final history = await reclaimerService.getAuditHistory();
      expect(history.isNotEmpty, isTrue);
      expect(history.first.totalFundsReclaimed, 250000.0);
      expect(history.first.destinationPocketName, 'Main Wallet');
      expect(history.first.reclaimedSubpocketsCount, 1);
      expect(history.first.items.any((i) => i.name == 'Concert Tickets'), isTrue);

      // Test clearing audit logs
      await reclaimerService.clearAuditHistory();
      final cleared = await reclaimerService.getAuditHistory();
      expect(cleared, isEmpty);
    });

    test('autoReclaimOnPocketDeleted triggers automatically and sweeps child envelopes', () async {
      // Attach subpocket to 'pocket_bank'
      await pocketRepo.saveSubpocket(
        const Subpocket(
          id: 'sub_bca_reserve',
          pocketId: 'pocket_bank',
          name: 'Taxes Reserve',
          balance: 800000.0,
          targetAmount: 1000000.0,
        ),
      );

      // Delete 'pocket_bank' via pocketService
      final mainBefore = pocketService.getPocketById('pocket_main')!.balance;
      await pocketService.deletePocket('pocket_bank');

      // Main Wallet should have received the Rp 800.000 from the deleted pocket's subpocket
      final mainAfter = pocketService.getPocketById('pocket_main')!.balance;
      expect(mainAfter, mainBefore + 800000.0);

      // Subpocket should now be deleted
      final activeSubs = await pocketRepo.getSubpockets('pocket_bank');
      expect(activeSubs, isEmpty);
    });

    test('Handles explicit target pocket and edge-case fund recovery', () async {
      // Insert stranded orphan subpocket
      await pocketRepo.saveSubpocket(
        const Subpocket(
          id: 'sub_lonely',
          pocketId: 'obsolete_parent',
          name: 'Emergency Stash',
          balance: 350000.0,
          targetAmount: 350000.0,
        ),
      );

      final execution = await reclaimerService.reclaimOrphans(
        targetPocketId: 'pocket_main',
        userId: testUserId,
      );

      expect(execution.reclaimedSubpocketsCount, 1);
      expect(execution.totalFundsReclaimed, 350000.0);
      expect(execution.destinationPocketName, 'Main Wallet');

      // Verify Main Wallet received the 350,000 IDR
      final pocket = pocketService.getPocketById('pocket_main');
      expect(pocket, isNotNull);
      expect(pocket!.balance, 1350000.0);
    });
  });
}
