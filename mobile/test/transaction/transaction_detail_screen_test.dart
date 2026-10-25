import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/transaction_audit_entry.dart';
import 'package:peggy/domain/models/receipt_attestation.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/providers/notification_provider.dart';
import 'package:peggy/presentation/providers/activity_provider.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/presentation/screens/transaction_detail_screen.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (MethodCall methodCall) async => null,
    );
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await AppDatabase().initInMemory();
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(
      envString:
          'SUPABASE_URL=https://placeholder.supabase.co\nSUPABASE_ANON_KEY=placeholder-anon-key\nAPI_BASE_URL=http://localhost:8080\n',
    );
    try {
      await Supabase.initialize(
        url: 'https://placeholder.supabase.co',
        anonKey: 'placeholder-anon-key',
      );
    } catch (_) {
      // Already initialized
    }
  });

  tearDownAll(() async {
    await AppDatabase().close();
  });

  final testTransaction = Transaction(
    id: 'tx-detail-test-101',
    title: 'Starbucks Coffee',
    amount: 65000.0,
    type: TransactionType.expense,
    category: 'food',
    date: DateTime(2026, 10, 16, 14, 30),
    description: 'Afternoon latte meeting with client',
    institution: 'Bank BCA',
    attachmentUrl: 'receipt_starbucks_101.jpg',
    syncStatus: SyncStatus.synced,
  );

  Widget buildTestWidget(Transaction tx, {List<TransactionAuditEntry>? auditHistory, ReceiptAttestation? attestation}) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeProvider>.value(value: ThemeProvider()),
        ChangeNotifierProvider<NotificationProvider>.value(value: NotificationProvider()),
        ChangeNotifierProvider<ActivityProvider>.value(value: ActivityProvider()),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: TransactionDetailScreen(
          transaction: tx,
          initialAuditHistory: auditHistory ?? const [],
          initialAttestation: attestation ?? (tx.attachmentUrl != null
              ? ReceiptAttestation(
                  id: 'mock_att_1',
                  receiptId: 'rcpt_1',
                  userId: 'user_1',
                  sha256Hash: 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
                  fileSizeBytes: 2048,
                  fileName: tx.attachmentUrl!,
                  mimeType: 'image/jpeg',
                  capturedAt: DateTime.utc(2026, 10, 16),
                  attestationTimestamp: DateTime.utc(2026, 10, 16),
                  deviceId: 'PEG-DEV-TEST01',
                  signature: 'sig_mock',
                  keyId: 'peggy_attest_v1',
                  createdAt: DateTime.utc(2026, 10, 16),
                )
              : null),
        ),
      ),
    );
  }

  testWidgets('TransactionDetailScreen mounts and displays full transaction details', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget(testTransaction));
    await tester.pumpAndSettle();

    // Title / Merchant
    expect(find.text('Starbucks Coffee'), findsOneWidget);

    // Formatted Amount
    expect(find.textContaining('65,000'), findsWidgets);
    expect(find.text('- Rp 65,000'), findsOneWidget);

    // Lifecycle status badge
    expect(find.text('Active'), findsOneWidget);

    // Category
    expect(find.text('Food'), findsWidgets);

    // Institution
    expect(find.text('Bank BCA'), findsOneWidget);

    // Notes
    expect(find.text('Afternoon latte meeting with client'), findsOneWidget);

    // Receipt attachment
    expect(find.text('receipt_starbucks_101.jpg'), findsOneWidget);

    // Actions
    expect(find.byTooltip('Edit'), findsOneWidget);
    expect(find.byTooltip('Duplicate'), findsOneWidget);
    expect(find.byTooltip('Delete'), findsOneWidget);

    // Audit section
    expect(find.text('Audit & Correction History'), findsOneWidget);
    expect(find.text('Transaction Created'), findsOneWidget);
  });

  testWidgets('TransactionDetailScreen displays lifecycle badge and audit timeline with correction events', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final auditedTx = testTransaction.copyWith(version: 2);
    final auditLogs = [
      TransactionAuditEntry(
        id: 'audit-1',
        transactionId: auditedTx.id,
        userId: 'user-1',
        action: 'created',
        reason: 'Initial purchase entry',
        balanceDelta: -50000.0,
        createdAt: DateTime(2026, 10, 16, 14, 30),
      ),
      TransactionAuditEntry(
        id: 'audit-2',
        transactionId: auditedTx.id,
        userId: 'user-1',
        action: 'edited',
        reason: 'Included pastry fee',
        previousValues: {'amount': 50000.0},
        newValues: {'amount': 65000.0},
        balanceDelta: -15000.0,
        createdAt: DateTime(2026, 10, 16, 15, 0),
      ),
    ];

    await tester.pumpWidget(buildTestWidget(auditedTx, auditHistory: auditLogs));
    await tester.pumpAndSettle();

    // Edited version badge
    expect(find.text('Edited (v2)'), findsOneWidget);

    // Audit timeline nodes
    expect(find.text('Transaction Created'), findsOneWidget);
    expect(find.text('Transaction Updated'), findsOneWidget);
    expect(find.text('Reason: Included pastry fee'), findsOneWidget);
    expect(find.textContaining('50000.0 → 65000.0'), findsOneWidget);
  });

  testWidgets('TransactionDetailScreen for voided transaction displays VOID banner, status badge and restore action', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final voidedTx = testTransaction.copyWith(
      status: 'voided',
      correctionReason: 'Wrong receipt uploaded',
    );
    final auditLogs = [
      TransactionAuditEntry(
        id: 'audit-void-1',
        transactionId: voidedTx.id,
        userId: 'user-1',
        action: 'voided',
        reason: 'Wrong receipt uploaded',
        balanceDelta: 65000.0,
        createdAt: DateTime(2026, 10, 16, 16, 0),
      ),
    ];

    await tester.pumpWidget(buildTestWidget(voidedTx, auditHistory: auditLogs));
    await tester.pumpAndSettle();

    // VOIDED badge in hero header
    expect(find.text('VOIDED'), findsOneWidget);

    // Void banner and timeline node both display Transaction Voided
    expect(find.text('Transaction Voided'), findsNWidgets(2));
    expect(find.textContaining('Reason: Wrong receipt uploaded'), findsWidgets);

    // Restore action button in appBar and banner
    expect(find.byTooltip('Restore'), findsOneWidget);
    expect(find.text('Restore'), findsOneWidget);
  });

  testWidgets('TransactionDetailScreen receipt preview opens dialog', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget(testTransaction));
    await tester.pumpAndSettle();

    // Tap on receipt preview card
    final receiptCard = find.text('receipt_starbucks_101.jpg');
    expect(receiptCard, findsOneWidget);
    await tester.tap(receiptCard);
    await tester.pumpAndSettle();

    // Dialog preview open
    expect(find.text('Close Preview'), findsOneWidget);

    // Close preview
    await tester.tap(find.text('Close Preview'));
    await tester.pumpAndSettle();
    expect(find.text('Close Preview'), findsNothing);
  });

  testWidgets('TransactionDetailScreen duplicate presents confirmation dialog', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget(testTransaction));
    await tester.pumpAndSettle();

    // Tap duplicate action
    final duplicateBtn = find.byTooltip('Duplicate');
    expect(duplicateBtn, findsOneWidget);
    await tester.tap(duplicateBtn);
    await tester.pumpAndSettle();

    // Confirmation dialog open
    expect(find.text('Create a duplicate of "Starbucks Coffee" with today\'s date?'), findsOneWidget);

    // Cancel dialog
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Duplicate Transaction'), findsNothing);
  });

  testWidgets('TransactionDetailScreen delete presents confirmation dialog', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget(testTransaction));
    await tester.pumpAndSettle();

    // Tap delete action
    final deleteBtn = find.byTooltip('Delete');
    expect(deleteBtn, findsOneWidget);
    await tester.tap(deleteBtn);
    await tester.pumpAndSettle();

    // Confirmation dialog open
    expect(find.text('Are you sure you want to delete "Starbucks Coffee"? This cannot be undone.'), findsOneWidget);

    // Cancel deletion
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Transaction'), findsNothing);
  });
}
