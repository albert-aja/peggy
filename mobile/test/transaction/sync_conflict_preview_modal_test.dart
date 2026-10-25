import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:peggy/core/services/offline_sync_service.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_transaction_repository.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/data/models/sync_conflict_item.dart';
import 'package:peggy/presentation/widgets/sync_conflict_preview_modal.dart';

class MockApiDataServiceForModal implements ApiDataService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<Map<String, dynamic>> resolveConflict({
    required String operationId,
    required String clientId,
    int? serverTransactionId,
    required String resolutionType,
    required int expectedServerVersion,
    Map<String, dynamic>? localData,
  }) async {
    return {
      'code': 200,
      'data': {
        'operationId': operationId,
        'clientId': clientId,
        'status': 'SYNCED',
        'serverVersion': expectedServerVersion + 1,
        'message': 'OK',
      },
    };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late AppDatabase appDatabase;
  late LocalTransactionRepository repository;
  late MockApiDataServiceForModal mockApi;
  late OfflineSyncService syncService;

  setUp(() async {
    appDatabase = AppDatabase();
    await appDatabase.initInMemory();
    repository = LocalTransactionRepository(appDatabase: appDatabase);
    mockApi = MockApiDataServiceForModal();
    syncService = OfflineSyncService(repository: repository, api: mockApi);
    await syncService.initialLoadFuture;
  });

  tearDown(() async {
    await appDatabase.close();
  });

  Widget createWidgetUnderTest({List<SyncConflictItem>? conflicts}) {
    return MaterialApp(
      home: Scaffold(
        body: SyncConflictPreviewModal(
          syncService: syncService,
          initialConflicts: conflicts,
        ),
      ),
    );
  }

  testWidgets('Renders empty state when there are no unresolved conflicts', (tester) async {
    await tester.pumpWidget(createWidgetUnderTest(conflicts: []));
    await tester.pump();

    expect(find.text('Offline Sync Conflict Review'), findsOneWidget);
    expect(find.text('All Changes Synchronized'), findsOneWidget);
    expect(find.text('No pending conflicts. Your offline mutations have been safely reconciled.'), findsOneWidget);
  });

  testWidgets('Renders conflict card, side-by-side comparison, and resolution options', (tester) async {
    final conflict = SyncConflictItem(
      id: 'conflict-ui-1',
      operationId: 'op-ui-1',
      clientId: 'tx-ui-1',
      serverTransactionId: 5050,
      localPayload: {
        'title': 'Cafe Latte',
        'amount': 45000.0,
        'type': 'expense',
      },
      serverPayload: {
        'merchantName': 'Starbucks Reserve',
        'amount': 65000.0,
        'type': 'expense',
      },
      conflictingFields: ['amount', 'merchantName'],
      allowedResolutions: ['KEEP_LOCAL', 'KEEP_SERVER', 'MERGE_COMPATIBLE'],
      conflictReason: 'VERSION_MISMATCH',
      serverVersion: 3,
      localVersion: 1,
    );

    await tester.pumpWidget(createWidgetUnderTest(conflicts: [conflict]));
    await tester.pump();

    // Verify header and summary counts
    expect(find.text('Offline Sync Conflict Review'), findsOneWidget);
    expect(find.text('Awaiting Review: '), findsOneWidget);

    // Verify conflict card details (appears in title and comparison)
    expect(find.text('Cafe Latte'), findsNWidgets(2));
    expect(find.text('Diff: amount'), findsOneWidget);
    expect(find.text('Diff: merchantName'), findsOneWidget);

    // Verify side-by-side comparison
    expect(find.text('Your Local Change'), findsOneWidget);
    expect(find.text('Server State'), findsOneWidget);

    // Verify resolution options
    expect(find.text('Keep Local Version'), findsOneWidget);
    expect(find.text('Keep Server Version'), findsOneWidget);
    expect(find.text('Merge Compatible Fields'), findsOneWidget);
    expect(find.text('Leave Unresolved (Decide Later)'), findsOneWidget);

    // Verify resolution button
    expect(find.text('Confirm & Apply Resolution'), findsOneWidget);
  });
}
