import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/bank_notification_captured.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/bank_notification_listener_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/presentation/screens/bank_notification_listener_screen.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('com.example.peggy/bank_listener');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (MethodCall methodCall) async {
        if (methodCall.method == 'isNotificationListenerEnabled') return false;
        return null;
      },
    );
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await AppDatabase().initInMemory();
  });

  tearDownAll(() async {
    await AppDatabase().close();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    BankNotificationListenerService().preferencesNotifier.value =
        const BankListenerPreferences(isEnabled: true);
    BankNotificationListenerService().notificationsNotifier.value = [];
  });

  group('BankNotificationParser Regex & Heuristics Tests', () {
    test('Parses BCA transaction correctly', () {
      final parsed = BankNotificationParser.parse(
        packageName: 'com.bca',
        title: 'BCA Mobile',
        body: 'Transaksi Rp 75.000 ke KOPI KENANGAN berhasil.',
      );

      expect(parsed, isNotNull);
      expect(parsed!.amount, 75000.0);
      expect(parsed.type, TransactionType.expense);
      expect(parsed.merchantOrBeneficiary.toUpperCase(), contains('KOPI KENANGAN'));
      expect(parsed.category, 'Food & Drink');
      expect(parsed.institutionCode, 'BCA');
      expect(parsed.formattedAmount, contains('75.000'));
    });

    test('Parses Mandiri Livin QRIS transaction with Groceries heuristic', () {
      final parsed = BankNotificationParser.parse(
        packageName: 'com.bankmandiri.livin',
        title: 'Livin\' by Mandiri',
        body: 'Debit Rekening Rp 120.000 untuk Pembayaran QRIS di ALFAMART Berhasil.',
      );

      expect(parsed, isNotNull);
      expect(parsed!.amount, 120000.0);
      expect(parsed.type, TransactionType.expense);
      expect(parsed.merchantOrBeneficiary.toUpperCase(), contains('ALFAMART'));
      expect(parsed.category, 'Groceries');
      expect(parsed.institutionCode, 'MANDIRI');
    });

    test('Parses GoPay payment with Transportation heuristic', () {
      final parsed = BankNotificationParser.parse(
        packageName: 'com.gojek.app',
        title: 'GoPay: Pembayaran Sukses',
        body: 'Kamu berhasil bayar Rp 15.000 ke SPBU Pertamina via GoPay.',
      );

      expect(parsed, isNotNull);
      expect(parsed!.amount, 15000.0);
      expect(parsed.type, TransactionType.expense);
      expect(parsed.category, 'Transportation');
      expect(parsed.institutionCode, 'GOPAY');
    });

    test('Parses Incoming Transfer correctly as income', () {
      final parsed = BankNotificationParser.parse(
        packageName: 'id.co.bri.brimo',
        title: 'BRImo Transfer Masuk',
        body: 'Transfer Masuk: Anda menerima transfer Rp 1.500.000 dari SITI NURHALIZA.',
      );

      expect(parsed, isNotNull);
      expect(parsed!.amount, 1500000.0);
      expect(parsed.type, TransactionType.income);
      expect(parsed.merchantOrBeneficiary.toUpperCase(), contains('SITI'));
    });

    test('Non-banking notification without amount returns null', () {
      final parsed = BankNotificationParser.parse(
        packageName: 'com.whatsapp',
        title: 'John Doe',
        body: 'Hello, how are you doing today?',
      );

      expect(parsed, isNull);
    });
  });

  group('BankListenerPreferences Tests', () {
    test('Serialization and copyWith roundtrip', () {
      const prefs = BankListenerPreferences(
        isEnabled: true,
        autoLogMode: AutoLogMode.instantSilentAutoLog,
        minAmountThreshold: 10000,
        deduplicationWindowMinutes: 10,
        autoTagCategory: true,
      );

      final json = prefs.toJson();
      final deserialized = BankListenerPreferences.fromJson(json);

      expect(deserialized.isEnabled, isTrue);
      expect(deserialized.autoLogMode, AutoLogMode.instantSilentAutoLog);
      expect(deserialized.minAmountThreshold, 10000.0);
      expect(deserialized.deduplicationWindowMinutes, 10);
      expect(deserialized.autoTagCategory, isTrue);
    });
  });

  group('BankNotificationListenerService Unit Tests', () {
    late BankNotificationListenerService service;

    setUp(() {
      service = BankNotificationListenerService();
    });

    test('Discards incoming notification when opt-in is disabled', () async {
      await service.updatePreferences(
        service.preferencesNotifier.value.copyWith(isEnabled: false),
      );

      final result = await service.processIncomingNotification(
        packageName: 'com.bca',
        title: 'BCA Mobile',
        body: 'Transaksi Rp 50.000 ke STARBUCKS berhasil.',
      );

      expect(result, isNull);
      expect(service.notificationsNotifier.value.isEmpty, isTrue);
    });

    test('Processes and captures notification when enabled', () async {
      await service.updatePreferences(
        service.preferencesNotifier.value.copyWith(isEnabled: true),
      );

      final result = await service.processIncomingNotification(
        packageName: 'com.bca',
        title: 'BCA Mobile',
        body: 'Transaksi Rp 65.000 ke KOPI KENANGAN berhasil.',
      );

      expect(result, isNotNull);
      expect(result!.amount, 65000.0);
      expect(result.status, CapturedNotificationStatus.pending);
      expect(service.notificationsNotifier.value.isNotEmpty, isTrue);
    });

    test('1-Tap Auto-Log creates ledger transaction and marks notification as logged',
        () async {
      await service.updatePreferences(
        service.preferencesNotifier.value.copyWith(isEnabled: true),
      );

      final captured = await service.processIncomingNotification(
        packageName: 'ovo.id',
        title: 'OVO Payment',
        body: 'Pembayaran Rp 40.000 di HOKBEN berhasil.',
      );
      expect(captured, isNotNull);

      final txId = await service.logTransaction(captured!);
      expect(txId.isNotEmpty, isTrue);

      final updated = service.notificationsNotifier.value.firstWhere((n) => n.id == captured.id);
      expect(updated.status, CapturedNotificationStatus.logged);
      expect(updated.loggedTransactionId, txId);

      // Verify transaction in TransactionService
      final allTx = TransactionService().getAllTransactions();
      expect(allTx.any((t) => t.id == txId), isTrue);
    });

    test('Detects duplicate transaction logged within window', () async {
      // 1. Pre-log a transaction of Rp 88.000
      final now = DateTime.now();
      await TransactionService().addTransaction(
        Transaction(
          id: '',
          title: 'ALFAMART',
          amount: 88000.0,
          type: TransactionType.expense,
          category: 'Groceries',
          date: now,
        ),
      );

      // 2. Incoming notification arrives with identical amount within 1 min
      final incoming = await service.processIncomingNotification(
        packageName: 'id.co.bri.brimo',
        title: 'BRImo',
        body: 'Transaksi QRIS BRImo Rp 88.000 di ALFAMART Berhasil.',
        timestamp: now.add(const Duration(seconds: 30)),
      );

      expect(incoming, isNotNull);
      expect(incoming!.status, CapturedNotificationStatus.duplicate);
    });
  });

  group('BankNotificationListenerScreen Widget Tests', () {
    testWidgets('Renders screen, simulator test bench, and simulates push alert',
        (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          home: BankNotificationListenerScreen(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Verify Title and Hero card
      expect(find.text('Bank Notification Listener'), findsOneWidget);
      expect(find.text('P4 — Bank Push Listener'), findsOneWidget);
      expect(find.text('Opt-in listener for Indonesian m-banking & e-wallets'), findsOneWidget);

      // Verify Permission Banner
      expect(find.textContaining('Notification Access'), findsWidgets);

      // Verify Mode selection
      expect(find.text('1-Tap Review Queue (Recommended)'), findsOneWidget);
      expect(find.text('Instant Silent Auto-Log'), findsOneWidget);

      // Verify Simulator Card
      expect(find.text('Bank Notification Test Bench & Simulator'), findsOneWidget);
      expect(find.text('Simulate Incoming Push Alert'), findsOneWidget);

      // Tap Simulate Incoming Push Alert button
      await tester.tap(find.text('Simulate Incoming Push Alert'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Verify notification appears in captured feed
      expect(find.text('1-Tap Auto-Log'), findsOneWidget);
      expect(find.text('Dismiss'), findsOneWidget);

      // Dismiss simulation snackbar so frames settle cleanly
      ScaffoldMessenger.of(tester.element(find.byType(BankNotificationListenerScreen))).clearSnackBars();
      await tester.pump();

      // Ensure button is fully scrolled into view for hit testing
      await tester.ensureVisible(find.text('1-Tap Auto-Log'));
      await tester.pump();

      // Tap 1-Tap Auto-Log within runAsync so SQLite FFI async completes cleanly
      await tester.runAsync(() async {
        await tester.tap(find.text('1-Tap Auto-Log'));
        for (int i = 0; i < 20; i++) {
          if (BankNotificationListenerService().notificationsNotifier.value.isNotEmpty &&
              BankNotificationListenerService().notificationsNotifier.value.first.status ==
                  CapturedNotificationStatus.logged) {
            break;
          }
          await Future.delayed(const Duration(milliseconds: 50));
        }
      });
      await tester.pump();

      // Notification now shows Logged badge
      expect(find.textContaining('Logged to ledger'), findsOneWidget);
    });
  });
}
