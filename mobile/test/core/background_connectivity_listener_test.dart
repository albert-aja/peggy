import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:peggy/core/services/background_connectivity_listener.dart';
import 'package:peggy/core/services/offline_sync_service.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_transaction_repository.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/data/models/sync_outbox_item.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/presentation/widgets/connectivity_status_banner.dart';

class MockApiForConnectivity implements ApiDataService {
  int syncCalls = 0;
  List<Map<String, dynamic>> lastOperations = [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<Map<String, dynamic>> syncTransactionsBatch(
    List<Map<String, dynamic>> operations,
  ) async {
    syncCalls++;
    lastOperations = operations;
    return {
      'status': 'SUCCESS',
      'data': {
        'results': operations.map((op) {
          return {
            'operationId': op['operationId'],
            'status': 'SYNCED',
            'serverTransactionId': 999,
            'serverVersion': (op['version'] as int? ?? 1) + 1,
          };
        }).toList(),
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
  late MockApiForConnectivity mockApi;
  late OfflineSyncService syncService;

  setUp(() async {
    appDatabase = AppDatabase();
    await appDatabase.initInMemory();
    repository = LocalTransactionRepository(appDatabase: appDatabase);
    mockApi = MockApiForConnectivity();
    syncService = OfflineSyncService(repository: repository, api: mockApi);
    await syncService.initialLoadFuture;
  });

  tearDown(() async {
    syncService.cancelRetries();
    await appDatabase.close();
  });

  group('BackgroundConnectivityListener Unit Tests', () {
    test('hasActiveConnection and resolvePrimaryInterface identify interfaces accurately', () {
      expect(BackgroundConnectivityListener.hasActiveConnection([]), isFalse);
      expect(
        BackgroundConnectivityListener.hasActiveConnection([ConnectivityResult.none]),
        isFalse,
      );
      expect(
        BackgroundConnectivityListener.hasActiveConnection([ConnectivityResult.wifi]),
        isTrue,
      );
      expect(
        BackgroundConnectivityListener.hasActiveConnection([
          ConnectivityResult.none,
          ConnectivityResult.mobile,
        ]),
        isTrue,
      );

      expect(
        BackgroundConnectivityListener.resolvePrimaryInterface([]),
        ConnectivityResult.none,
      );
      expect(
        BackgroundConnectivityListener.resolvePrimaryInterface([ConnectivityResult.none]),
        ConnectivityResult.none,
      );
      expect(
        BackgroundConnectivityListener.resolvePrimaryInterface([ConnectivityResult.wifi]),
        ConnectivityResult.wifi,
      );
      expect(
        BackgroundConnectivityListener.resolvePrimaryInterface([
          ConnectivityResult.none,
          ConnectivityResult.mobile,
        ]),
        ConnectivityResult.mobile,
      );
    });

    test('Initial check detects offline state and reflects on syncService', () async {
      final streamController = StreamController<List<ConnectivityResult>>.broadcast();

      final listener = BackgroundConnectivityListener.createCustom(
        syncService: syncService,
        customStream: streamController.stream,
        customChecker: () async => [ConnectivityResult.none],
      );

      await listener.initialize();

      expect(listener.isConnected.value, isFalse);
      expect(listener.primaryInterface.value, ConnectivityResult.none);
      expect(syncService.isOnline.value, isFalse);

      listener.dispose();
      await streamController.close();
    });

    test('Reconnection from offline triggers debounced background sync of pending outbox items', () async {
      final streamController = StreamController<List<ConnectivityResult>>.broadcast();

      // Seed an offline transaction into the local repository and outbox
      final tx = Transaction(
        id: 'tx-bg-conn-1',
        title: 'Dinner at Warung',
        amount: 45000.0,
        type: TransactionType.expense,
        category: 'food',
        date: DateTime.now(),
        userId: 'guest_user',
      );
      await repository.saveTransactionWithOutbox(
        tx,
        SyncOutboxItem(
          operationId: 'op-bg-1',
          userId: 'guest_user',
          entityType: 'transaction',
          entityId: tx.id,
          operationType: 'CREATE',
          payload: tx.toMap(),
          version: 1,
        ),
      );

      await syncService.refreshPendingCount();
      expect(syncService.pendingCount.value, 1);

      bool reconnectedFired = false;
      int completedSyncedCount = 0;

      final listener = BackgroundConnectivityListener.createCustom(
        syncService: syncService,
        debounceDuration: const Duration(milliseconds: 50),
        customStream: streamController.stream,
        customChecker: () async => [ConnectivityResult.none], // starts offline
      );

      listener.addOnReconnectedCallback(() {
        reconnectedFired = true;
      });
      listener.addOnSyncCompletedCallback((synced, conflicts) {
        completedSyncedCount = synced;
      });

      await listener.initialize();
      expect(listener.isConnected.value, isFalse);

      // Now emit reconnection to Wi-Fi
      streamController.add([ConnectivityResult.wifi]);

      // Give debounce timer time to fire and sync to complete
      await Future.delayed(const Duration(milliseconds: 150));

      expect(listener.isConnected.value, isTrue);
      expect(listener.primaryInterface.value, ConnectivityResult.wifi);
      expect(reconnectedFired, isTrue);
      expect(completedSyncedCount, 1);
      expect(mockApi.syncCalls, 1);
      expect(syncService.pendingCount.value, 0);
      expect(listener.totalAutoSyncCount.value, 1);

      listener.dispose();
      await streamController.close();
    });

    test('Flapping network connection absorbs rapid events and executes sync once', () async {
      final streamController = StreamController<List<ConnectivityResult>>.broadcast();

      final listener = BackgroundConnectivityListener.createCustom(
        syncService: syncService,
        debounceDuration: const Duration(milliseconds: 80),
        customStream: streamController.stream,
        customChecker: () async => [ConnectivityResult.none],
      );

      int reconnectedCalls = 0;
      listener.addOnReconnectedCallback(() {
        reconnectedCalls++;
      });

      await listener.initialize();

      // Emit rapid changes (offline -> wifi -> mobile -> wifi) in under 80ms
      streamController.add([ConnectivityResult.wifi]);
      await Future.delayed(const Duration(milliseconds: 20));
      streamController.add([ConnectivityResult.mobile]);
      await Future.delayed(const Duration(milliseconds: 20));
      streamController.add([ConnectivityResult.wifi]);

      // Wait for debounce to settle
      await Future.delayed(const Duration(milliseconds: 150));

      expect(reconnectedCalls, 1);
      expect(listener.isConnected.value, isTrue);

      listener.dispose();
      await streamController.close();
    });

    test('Going offline updates state and cancels active debounce timer', () async {
      final streamController = StreamController<List<ConnectivityResult>>.broadcast();

      final listener = BackgroundConnectivityListener.createCustom(
        syncService: syncService,
        debounceDuration: const Duration(milliseconds: 100),
        customStream: streamController.stream,
        customChecker: () async => [ConnectivityResult.wifi],
      );

      bool lastReportedOnline = true;
      listener.addOnConnectivityStateChangedCallback((isOnline, primary) {
        lastReportedOnline = isOnline;
      });

      await listener.initialize();
      expect(listener.isConnected.value, isTrue);

      // Emit offline event
      streamController.add([ConnectivityResult.none]);
      await Future.delayed(const Duration(milliseconds: 20));

      expect(listener.isConnected.value, isFalse);
      expect(lastReportedOnline, isFalse);
      expect(syncService.isOnline.value, isFalse);

      listener.dispose();
      await streamController.close();
    });

    test('App resumed lifecycle checks connectivity and triggers background sync', () async {
      final streamController = StreamController<List<ConnectivityResult>>.broadcast();

      final listener = BackgroundConnectivityListener.createCustom(
        syncService: syncService,
        customStream: streamController.stream,
        customChecker: () async => [ConnectivityResult.wifi],
      );

      await listener.initialize();

      // Simulate app resumed
      listener.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await Future.delayed(const Duration(milliseconds: 50));

      expect(listener.isConnected.value, isTrue);

      listener.dispose();
      await streamController.close();
    });
  });

  group('ConnectivityStatusBanner Widget Tests', () {
    testWidgets('Renders offline notice when disconnected and hides when online', (tester) async {
      final streamController = StreamController<List<ConnectivityResult>>.broadcast();

      final listener = BackgroundConnectivityListener.createCustom(
        syncService: syncService,
        customStream: streamController.stream,
        customChecker: () async => [ConnectivityResult.none],
      );

      await listener.initialize();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ConnectivityStatusBanner(
              connectivityListener: listener,
              syncService: syncService,
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Should show offline text
      expect(find.textContaining('Offline Mode'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);

      // Transition to online
      streamController.add([ConnectivityResult.wifi]);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 350));

      // Banner fades away
      expect(find.textContaining('Offline Mode'), findsNothing);

      listener.dispose();
      await streamController.close();
    });
  });
}
