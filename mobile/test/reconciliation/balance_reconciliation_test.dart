import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_reconciliation_repository.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/reconciliation_record.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/reconciliation_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/balance_reconciliation_screen.dart';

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
    } catch (_) {}
  });

  group('Balance Reconciliation Domain & Diagnosis Tests', () {
    late AppDatabase appDatabase;
    late PocketService pocketService;
    late TransactionService txService;
    late ReconciliationService reconciliationService;

    const testPocket = Pocket(
      id: '101',
      name: 'BCA Checking',
      type: PocketType.bank,
      balance: 1500000.0,
      currency: 'IDR',
      institutionId: 'Bank Central Asia (BCA)',
    );

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      appDatabase = AppDatabase();
      await appDatabase.initInMemory();

      pocketService = PocketService();
      await pocketService.initialize();
      await pocketService.updatePocket(testPocket);

      txService = TransactionService();
      await txService.initialize();

      reconciliationService = ReconciliationService(
        pocketService: pocketService,
        txService: txService,
        repo: LocalReconciliationRepository(appDatabase: appDatabase),
      );
    });

    tearDown(() async {
      await Future.delayed(const Duration(milliseconds: 50));
      await appDatabase.close();
    });

    test('Diagnoses perfect balance match when actual equals recorded', () {
      final diagnosis = reconciliationService.diagnose(
        pocket: testPocket,
        actualBalance: 1500000.0,
      );

      expect(diagnosis.isBalanced, isTrue);
      expect(diagnosis.hasDiscrepancy, isFalse);
      expect(diagnosis.discrepancy, 0.0);
      expect(diagnosis.discrepancyMagnitude, 0.0);
    });

    test('Diagnoses higher bank balance (unlogged income or refund)', () {
      final diagnosis = reconciliationService.diagnose(
        pocket: testPocket,
        actualBalance: 1550000.0, // Bank has 50k more
      );

      expect(diagnosis.isBalanced, isFalse);
      expect(diagnosis.hasDiscrepancy, isTrue);
      expect(diagnosis.isBankHigher, isTrue);
      expect(diagnosis.isBankLower, isFalse);
      expect(diagnosis.discrepancy, 50000.0);
      expect(diagnosis.discrepancyMagnitude, 50000.0);
      expect(diagnosis.suggestedTransactionType, TransactionType.income);
      expect(diagnosis.suggestedResolutionNote.toLowerCase(), contains('more'));
    });

    test('Diagnoses lower bank balance (unlogged expense or bank fee)', () {
      final diagnosis = reconciliationService.diagnose(
        pocket: testPocket,
        actualBalance: 1475000.0, // Bank has 25k less
      );

      expect(diagnosis.isBalanced, isFalse);
      expect(diagnosis.hasDiscrepancy, isTrue);
      expect(diagnosis.isBankLower, isTrue);
      expect(diagnosis.isBankHigher, isFalse);
      expect(diagnosis.discrepancy, -25000.0);
      expect(diagnosis.discrepancyMagnitude, 25000.0);
      expect(diagnosis.suggestedTransactionType, TransactionType.expense);
      expect(diagnosis.suggestedResolutionNote.toLowerCase(), contains('less'));
    });

    test('Identifies duplicate transactions matching discrepancy amount', () async {
      await txService.addTransaction(
        Transaction(
          id: 'tx_dup_1',
          title: 'Coffee at Kopi Kenangan',
          amount: 50000.0,
          type: TransactionType.expense,
          category: 'food',
          date: DateTime.now(),
          pocketId: int.tryParse(testPocket.id),
        ),
      );

      // Diagnosis with bank showing 50k difference
      final diagnosis = reconciliationService.diagnose(
        pocket: testPocket,
        actualBalance: testPocket.balance + 50000.0,
      );

      expect(diagnosis.potentialDuplicates.isNotEmpty, isTrue);
      expect(diagnosis.potentialDuplicates.any((t) => t.amount == 50000.0), isTrue);
    });
  });

  group('Explicit Resolution Actions Unit Tests', () {
    late AppDatabase appDatabase;
    late PocketService pocketService;
    late TransactionService txService;
    late ReconciliationService reconciliationService;

    const testPocket = Pocket(
      id: '202',
      name: 'GoPay Wallet',
      type: PocketType.ewallet,
      balance: 300000.0,
      currency: 'IDR',
      institutionId: 'GoPay',
    );

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      appDatabase = AppDatabase();
      await appDatabase.initInMemory();

      pocketService = PocketService();
      await pocketService.initialize();
      await pocketService.updatePocket(testPocket);

      txService = TransactionService();
      await txService.initialize();

      reconciliationService = ReconciliationService(
        pocketService: pocketService,
        txService: txService,
        repo: LocalReconciliationRepository(appDatabase: appDatabase),
      );
    });

    tearDown(() async {
      await Future.delayed(const Duration(milliseconds: 50));
      await appDatabase.close();
    });

    test('Resolution 1: resolveWithMissedTransaction logs an authentic transaction and updates balance', () async {
      // Bank actually has 275,000 (discrepancy: -25,000 missed coffee expense)
      const actualBankBalance = 275000.0;

      final record = await reconciliationService.resolveWithMissedTransaction(
        pocket: testPocket,
        actualBalance: actualBankBalance,
        title: 'Morning Latte',
        amount: 25000.0,
        type: TransactionType.expense,
        category: 'food',
        description: 'Forgotten coffee receipt',
      );

      expect(record.status, ReconciliationStatus.resolvedTransaction);
      expect(record.resolutionDetails, contains('Morning Latte'));
      expect(record.actualBalance, actualBankBalance);

      // Verify that Pocket balance in service is now updated
      final updatedPocket = pocketService.getPocketById(testPocket.id);
      expect(updatedPocket?.balance, 275000.0);

      // Verify authentic transaction exists in TransactionService
      final allTx = txService.getAllTransactions();
      expect(allTx.any((t) => t.title == 'Morning Latte' && t.amount == 25000.0), isTrue);
    });

    test('Resolution 2: resolveWithAdjustmentEntry creates auditable adjustment transaction', () async {
      const actualBankBalance = 290000.0;

      final record = await reconciliationService.resolveWithAdjustmentEntry(
        pocket: testPocket,
        actualBalance: actualBankBalance,
        discrepancy: -10000.0,
        reason: 'Monthly Account Admin Fee',
      );

      expect(record.status, ReconciliationStatus.resolvedAdjustment);
      expect(record.resolutionDetails?.toLowerCase(), contains('adjustment'));
      expect(record.actualBalance, actualBankBalance);

      // Verify pocket balance updated
      final updatedPocket = pocketService.getPocketById(testPocket.id);
      expect(updatedPocket?.balance, 290000.0);

      // Verify adjustment transaction created
      final allTx = txService.getAllTransactions();
      expect(allTx.any((t) => t.title.contains('Admin Fee') || t.title.contains('Adjustment')), isTrue);
    });

    test('Resolution 3: resolveWithOpeningBalanceCorrection explicitly updates baseline', () async {
      const actualBankBalance = 500000.0;

      final record = await reconciliationService.resolveWithOpeningBalanceCorrection(
        pocket: testPocket,
        actualBalance: actualBankBalance,
        newOpeningBalance: 500000.0,
        reason: 'Initial wallet balance was recorded with missing 200k cash deposit',
      );

      expect(record.status, ReconciliationStatus.resolvedOpeningBalance);
      expect(record.recordedBalance, 500000.0);

      final updatedPocket = pocketService.getPocketById(testPocket.id);
      expect(updatedPocket?.balance, 500000.0);
    });

    test('Resolution 4: markAsVerified records successful check and saves to audit history', () async {
      final record = await reconciliationService.markAsVerified(
        pocket: testPocket,
        actualBalance: 300000.0,
      );

      expect(record.status, ReconciliationStatus.matched);
      expect(record.isBalanced, isTrue);

      // Check history
      final history = await reconciliationService.getHistory(testPocket.id);
      expect(history.isNotEmpty, isTrue);
      expect(history.first.id, record.id);

      final latest = await reconciliationService.getLastReconciliation(testPocket.id);
      expect(latest?.id, record.id);
    });
  });

  group('BalanceReconciliationScreen Widget Tests', () {
    late AppDatabase appDatabase;
    const testPocket = Pocket(
      id: '1',
      name: 'Main Wallet',
      type: PocketType.cash,
      balance: 1500000.0,
      currency: 'IDR',
    );

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      appDatabase = AppDatabase();
      await appDatabase.initInMemory();

      final pocketService = PocketService();
      await pocketService.initialize();
      await pocketService.updatePocket(testPocket);

      final txService = TransactionService();
      await txService.initialize();
    });

    tearDown(() async {
      await Future.delayed(const Duration(milliseconds: 50));
      await appDatabase.close();
    });

    Widget buildTestWidget(Widget child) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: child,
        ),
      );
    }

    testWidgets('BalanceReconciliationScreen mounts and calculates live discrepancy', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.runAsync(() async {
        await tester.pumpWidget(buildTestWidget(const BalanceReconciliationScreen(initialPocket: testPocket)));
        await Future.delayed(const Duration(milliseconds: 300));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Screen title and recorded balance should be visible
      expect(find.text('Balance Reconciliation'), findsOneWidget);
      expect(find.text("Peggy's Recorded Balance"), findsOneWidget);

      // Enter matching actual balance: 1,500,000
      final textField = find.byType(TextField);
      expect(textField, findsOneWidget);

      await tester.enterText(textField, '1500000');
      await tester.pump(const Duration(milliseconds: 100));

      // Should show matching celebration banner
      expect(find.textContaining('Balances Match Perfectly!'), findsOneWidget);
      expect(find.text('Save Reconciliation Check'), findsOneWidget);

      // Enter mismatched actual balance: 1,400,000 (100k discrepancy)
      await tester.enterText(textField, '1400000');
      await tester.pump(const Duration(milliseconds: 100));

      // Should show discrepancy banner & explicit resolution options
      expect(find.textContaining('Discrepancy:'), findsOneWidget);
      expect(find.text('Explicit Resolution Options'), findsOneWidget);
      expect(find.textContaining('Log Missed Expense'), findsOneWidget);
      expect(find.textContaining('Create Auditable Adjustment Entry'), findsOneWidget);
      expect(find.textContaining('Correct Starting Opening Balance'), findsOneWidget);
    });
  });
}

