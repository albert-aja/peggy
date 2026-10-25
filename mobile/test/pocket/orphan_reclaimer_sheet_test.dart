import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_goal_repository.dart';
import 'package:peggy/data/datasources/local/local_pocket_repository.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/domain/services/goal_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/domain/services/orphan_reclaimer_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/presentation/widgets/orphan_reclaimer_sheet.dart';

class MockApiDataService implements ApiDataService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<List<Map<String, dynamic>>> getPockets() async => [];

  @override
  Future<Map<String, dynamic>> updatePocket(String id, Map<String, dynamic> data) async => {};
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('OrphanReclaimerSheet Widget Tests', () {
    late AppDatabase appDatabase;
    late LocalPocketRepository pocketRepo;
    late LocalGoalRepository goalRepo;
    late PocketService pocketService;
    late GoalService goalService;
    late TransactionService txService;
    late OrphanReclaimerService reclaimerService;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      appDatabase = AppDatabase();
      await appDatabase.initInMemory();

      pocketRepo = LocalPocketRepository(appDatabase: appDatabase);
      goalRepo = LocalGoalRepository(appDatabase: appDatabase);
      pocketService = PocketService(
        repository: pocketRepo,
        api: MockApiDataService(),
      );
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

      await pocketRepo.saveAllPockets([
        const Pocket(
          id: '1',
          name: 'Main Wallet',
          type: PocketType.cash,
          balance: 2000000.0,
          currency: 'IDR',
        ),
        const Pocket(
          id: '2',
          name: 'BCA Account',
          type: PocketType.bank,
          balance: 5000000.0,
          currency: 'IDR',
        ),
      ], 'default_user');

      await pocketService.initialize();
      await goalService.initialize(userId: 'default_user');
    });

    tearDown(() async {
      await appDatabase.close();
    });

    testWidgets('Renders OrphanReclaimerSheet with healthy state', (tester) async {
      await tester.runAsync(() async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: OrphanReclaimerSheet(
                pocketService: pocketService,
                reclaimerService: reclaimerService,
              ),
            ),
          ),
        );
        await Future.delayed(const Duration(milliseconds: 300));
      });

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Envelope Reclaimer'), findsOneWidget);
      expect(find.text('Destination Pocket for Reclaimed Funds'), findsOneWidget);
      expect(find.text('Auto-Sweep on Pocket Deletion'), findsOneWidget);
      expect(find.text('Scan Now'), findsOneWidget);
    });

    testWidgets('Detects stranded orphan subpocket and displays orphan count', (tester) async {
      await tester.runAsync(() async {
        final db = await appDatabase.database;
        await db.insert('local_subpockets', {
          'id': 'orphan_sub_widget',
          'pocket_id': '999',
          'name': 'Stranded Vacation Cash',
          'balance': 350000.0,
          'target_amount': 500000.0,
          'type': 'spending',
          'version': 1,
          'sync_status': 'synced',
          'is_deleted': 0,
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        });

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: OrphanReclaimerSheet(
                pocketService: pocketService,
                reclaimerService: reclaimerService,
              ),
            ),
          ),
        );
        await Future.delayed(const Duration(milliseconds: 400));
      });

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Should show orphan count card
      expect(find.textContaining('Orphan Envelopes Found'), findsOneWidget);
      expect(find.text('Stranded Vacation Cash'), findsOneWidget);
      expect(find.textContaining('Reclaim Rp'), findsOneWidget);

      // Verify Auto-Sweep switch is rendered and interactive
      expect(find.byType(Switch), findsOneWidget);
      await tester.tap(find.byType(Switch));
      await tester.pump();
    });
  });
}
