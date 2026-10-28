import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/transaction_search_filter.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/presentation/screens/home_screen.dart';
import 'package:peggy/presentation/widgets/advanced_filter_bottom_sheet.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/providers/notification_provider.dart';
import 'package:peggy/presentation/providers/activity_provider.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';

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
    } catch (_) {
      // Already initialized
    }
  });

  Widget buildTestWidget() {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeProvider>.value(value: ThemeProvider()),
        ChangeNotifierProvider<NotificationProvider>.value(value: NotificationProvider()),
        ChangeNotifierProvider<ActivityProvider>.value(value: ActivityProvider()),
      ],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: Locale('en'),
        home: HomeScreen(),
      ),
    );
  }

  group('Pocket Type and Receipt Filter Widget & Unit Tests', () {
    final now = DateTime.now();

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final txService = TransactionService();
      await txService.initialize();

      // Clear existing transactions if any
      final existing = txService.getAllTransactions(includeVoided: true);
      for (final tx in existing) {
        await txService.deleteTransaction(tx.id);
      }

      // 1. Cash transaction with receipt
      await txService.addTransaction(
        Transaction(
          id: 'tx_cash_1',
          title: 'Cash Coffee',
          amount: 50000,
          type: TransactionType.expense,
          category: 'food',
          date: now,
          pocketId: 1, // Cash Pocket
          attachmentUrl: 'https://example.com/receipt_coffee.jpg',
        ),
      );

      // 2. Bank transaction without receipt
      await txService.addTransaction(
        Transaction(
          id: 'tx_bank_2',
          title: 'BCA Supermarket',
          amount: 250000,
          type: TransactionType.expense,
          category: 'groceries',
          date: now,
          pocketId: 2, // Bank Pocket
          attachmentUrl: null,
        ),
      );

      // 3. E-Wallet transaction with receipt
      await txService.addTransaction(
        Transaction(
          id: 'tx_ewallet_3',
          title: 'GoPay Topup Freelance',
          amount: 1000000,
          type: TransactionType.income,
          category: 'income',
          date: now,
          pocketId: 3, // E-Wallet Pocket
          attachmentUrl: 'https://example.com/invoice_freelance.pdf',
        ),
      );
    });

    testWidgets('Home Dashboard Chip Bar filters by Pocket Type and Receipt', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.runAsync(() async {
        await tester.pumpWidget(buildTestWidget());
        await Future.delayed(const Duration(milliseconds: 500));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // 1. Initial State: All 3 transactions visible
      expect(find.text('Cash Coffee'), findsOneWidget);
      expect(find.text('BCA Supermarket'), findsOneWidget);
      expect(find.text('GoPay Topup Freelance'), findsOneWidget);

      // Check pocket badge presence on transaction cards
      expect(find.byKey(const ValueKey('tx_card_pocket_type_tx_cash_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('tx_card_pocket_type_tx_bank_2')), findsOneWidget);
      expect(find.byKey(const ValueKey('tx_card_pocket_type_tx_ewallet_3')), findsOneWidget);

      // Check receipt icon on cards with receipts
      expect(find.byKey(const ValueKey('tx_card_receipt_tx_cash_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('tx_card_receipt_tx_ewallet_3')), findsOneWidget);
      expect(find.byKey(const ValueKey('tx_card_receipt_tx_bank_2')), findsNothing);

      // 2. Tap "Cash Only" chip
      final cashChip = find.byKey(const ValueKey('pocket_type_chip_cash'));
      expect(cashChip, findsOneWidget);
      await tester.ensureVisible(cashChip);
      await tester.tap(cashChip);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Cash Coffee'), findsOneWidget);
      expect(find.text('BCA Supermarket'), findsNothing);
      expect(find.text('GoPay Topup Freelance'), findsNothing);

      // 3. Tap "Bank Accounts Only" chip
      final bankChip = find.byKey(const ValueKey('pocket_type_chip_bank'));
      expect(bankChip, findsOneWidget);
      await tester.ensureVisible(bankChip);
      await tester.tap(bankChip);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Cash Coffee'), findsNothing);
      expect(find.text('BCA Supermarket'), findsOneWidget);
      expect(find.text('GoPay Topup Freelance'), findsNothing);

      // 4. Tap "E-Wallets Only" chip
      final ewalletChip = find.byKey(const ValueKey('pocket_type_chip_ewallet'));
      expect(ewalletChip, findsOneWidget);
      await tester.ensureVisible(ewalletChip);
      await tester.tap(ewalletChip);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Cash Coffee'), findsNothing);
      expect(find.text('BCA Supermarket'), findsNothing);
      expect(find.text('GoPay Topup Freelance'), findsOneWidget);

      // 5. Tap "All" chip to restore
      final allChip = find.byKey(const ValueKey('pocket_type_chip_all'));
      expect(allChip, findsOneWidget);
      await tester.ensureVisible(allChip);
      await tester.tap(allChip);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Cash Coffee'), findsOneWidget);
      expect(find.text('BCA Supermarket'), findsOneWidget);
      expect(find.text('GoPay Topup Freelance'), findsOneWidget);

      // 6. Tap "Has Receipt" filter chip
      final receiptChip = find.byKey(const ValueKey('filter_chip_has_receipt'));
      expect(receiptChip, findsOneWidget);
      await tester.ensureVisible(receiptChip);
      await tester.tap(receiptChip);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Only tx1 and tx3 have receipts
      expect(find.text('Cash Coffee'), findsOneWidget);
      expect(find.text('BCA Supermarket'), findsNothing);
      expect(find.text('GoPay Topup Freelance'), findsOneWidget);

      // Untap "Has Receipt"
      await tester.tap(receiptChip);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Cash Coffee'), findsOneWidget);
      expect(find.text('BCA Supermarket'), findsOneWidget);
      expect(find.text('GoPay Topup Freelance'), findsOneWidget);
    });

    test('TransactionSearchFilter correctly filters by pocketType and hasReceipt', () {
      final pocketMap = <int, PocketType>{
        1: PocketType.cash,
        2: PocketType.bank,
        3: PocketType.ewallet,
      };

      final txCashReceipt = Transaction(
        id: '1',
        title: 'A',
        amount: 10,
        type: TransactionType.expense,
        category: 'food',
        date: now,
        pocketId: 1,
        attachmentUrl: 'receipt.png',
      );
      final txBankNoReceipt = Transaction(
        id: '2',
        title: 'B',
        amount: 20,
        type: TransactionType.expense,
        category: 'bill',
        date: now,
        pocketId: 2,
        attachmentUrl: null,
      );

      // Filter by PocketType
      const cashFilter = TransactionSearchFilter(pocketType: PocketType.cash);
      expect(cashFilter.matches(txCashReceipt, pocketTypes: pocketMap), isTrue);
      expect(cashFilter.matches(txBankNoReceipt, pocketTypes: pocketMap), isFalse);

      // Filter by hasReceipt
      const receiptFilter = TransactionSearchFilter(hasReceipt: true);
      expect(receiptFilter.matches(txCashReceipt, pocketTypes: pocketMap), isTrue);
      expect(receiptFilter.matches(txBankNoReceipt, pocketTypes: pocketMap), isFalse);

      // Combined filter
      const combinedFilter = TransactionSearchFilter(
        pocketType: PocketType.bank,
        hasReceipt: true,
      );
      expect(combinedFilter.matches(txCashReceipt, pocketTypes: pocketMap), isFalse);
      expect(combinedFilter.matches(txBankNoReceipt, pocketTypes: pocketMap), isFalse);

      // JSON serialization
      final json = combinedFilter.toJson();
      expect(json['pocket_type'], 'bank');
      expect(json['has_receipt'], isTrue);

      final deserialized = TransactionSearchFilter.fromJson(json);
      expect(deserialized.pocketType, PocketType.bank);
      expect(deserialized.hasReceipt, isTrue);
    });
  });
}
