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
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/presentation/providers/activity_provider.dart';
import 'package:peggy/presentation/providers/notification_provider.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/pocket_screen.dart';
import 'package:peggy/presentation/screens/subpocket_detail_screen.dart';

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

  group('Pocket Model & PocketService Unit Tests', () {
    test('Pocket formats currency correctly for multiple currencies', () {
      const pIdr = Pocket(id: '1', name: 'Dompet', type: PocketType.cash, balance: 1500000, currency: 'IDR');
      const pUsd = Pocket(id: '2', name: 'USD Wallet', type: PocketType.bank, balance: 250, currency: 'USD');
      const pSgd = Pocket(id: '3', name: 'SGD Account', type: PocketType.ewallet, balance: 120, currency: 'SGD');

      expect(pIdr.currencySymbol, 'Rp');
      expect(pIdr.formattedBalance, contains('Rp'));
      expect(pIdr.formattedBalance, contains('1,500,000'));

      expect(pUsd.currencySymbol, '\$');
      expect(pUsd.formattedBalance, '\$ 250');

      expect(pSgd.currencySymbol, 'S\$');
      expect(pSgd.formattedBalance, 'S\$ 120');
    });

    test('PocketService CRUD and atomic fund transfer between pockets', () async {
      final service = PocketService();
      await service.initialize();

      final initialPockets = service.getAll();
      expect(initialPockets.isNotEmpty, isTrue);

      // Create pocket
      final created = await service.createPocket(
        name: 'Investment Pocket',
        type: PocketType.bank,
        currency: 'IDR',
        initialBalance: 5000000.0,
        institutionId: 'Bank Mandiri',
      );
      expect(created.name, 'Investment Pocket');
      expect(created.balance, 5000000.0);
      expect(created.institutionId, 'Bank Mandiri');

      // Update pocket
      await service.updatePocket(created.copyWith(name: 'Mandiri Savings'));
      final updated = service.getPocketById(created.id);
      expect(updated?.name, 'Mandiri Savings');

      // Transfer funds
      final source = service.getAll().first;
      final target = updated!;
      final sourceInitialBal = source.balance;
      final targetInitialBal = target.balance;
      const transferAmt = 200000.0;

      await service.transferBetweenPockets(
        fromPocketId: source.id,
        toPocketId: target.id,
        amount: transferAmt,
        notes: 'Monthly emergency fund',
      );

      final sourceAfter = service.getPocketById(source.id);
      final targetAfter = service.getPocketById(target.id);

      expect(sourceAfter?.balance, sourceInitialBal - transferAmt);
      expect(targetAfter?.balance, targetInitialBal + transferAmt);

      // Delete pocket
      await service.deletePocket(created.id);
      expect(service.getPocketById(created.id), isNull);
    });
  });

  Widget buildTestWidget(Widget child) {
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
        home: child,
      ),
    );
  }

  group('PocketScreen Widget Tests', () {
    testWidgets('PocketScreen mounts, displays balance and filters by pocket type', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.runAsync(() async {
        await tester.pumpWidget(buildTestWidget(const PocketScreen()));
        await Future.delayed(const Duration(milliseconds: 300));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // 1. Balance Summary Card and Quick Actions
      expect(find.text('Total Balance'), findsOneWidget);
      expect(find.byKey(const ValueKey('transfer_pockets_quick_action')), findsOneWidget);
      expect(find.byKey(const ValueKey('add_pocket_quick_action')), findsOneWidget);

      // 2. Type Filter Chips
      expect(find.byKey(const ValueKey('filter_all_pockets')), findsOneWidget);
      expect(find.byKey(const ValueKey('filter_cash_pockets')), findsOneWidget);
      expect(find.byKey(const ValueKey('filter_bank_pockets')), findsOneWidget);
      expect(find.byKey(const ValueKey('filter_ewallet_pockets')), findsOneWidget);

      // Tap Cash filter chip
      await tester.tap(find.byKey(const ValueKey('filter_cash_pockets')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Reset to All
      await tester.tap(find.byKey(const ValueKey('filter_all_pockets')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // 3. Open Transfer Sheet
      await tester.tap(find.byKey(const ValueKey('transfer_pockets_quick_action')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Transfer Between Pockets'), findsOneWidget);
      expect(find.byKey(const ValueKey('transfer_amount_field')), findsOneWidget);
      expect(find.byKey(const ValueKey('confirm_transfer_button')), findsOneWidget);
    });

    testWidgets('SubpocketDetailScreen mounts with History tab and pocket details', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Seed a transaction for pocket 1
      final txService = TransactionService();
      txService.addCachedTransactionForTesting(
        Transaction(
          id: 'test-pocket-tx-1',
          title: 'Morning Coffee',
          amount: 35000.0,
          type: TransactionType.expense,
          category: 'food',
          date: DateTime.now(),
          pocketId: 1,
        ),
      );

      const testPocket = Pocket(
        id: '1',
        name: 'Main Wallet',
        type: PocketType.cash,
        balance: 1500000.0,
        currency: 'IDR',
      );

      await tester.runAsync(() async {
        await tester.pumpWidget(buildTestWidget(const SubpocketDetailScreen(pocket: testPocket, autoFetch: false)));
        await Future.delayed(const Duration(milliseconds: 300));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verify title and pocket header
      expect(find.text('Main Wallet'), findsWidgets);

      // Verify 5 tabs
      expect(find.byKey(const ValueKey('pocket_tab_history')), findsOneWidget);
      expect(find.byKey(const ValueKey('pocket_tab_subpockets')), findsOneWidget);
      expect(find.byKey(const ValueKey('pocket_tab_discussion')), findsOneWidget);
      expect(find.byKey(const ValueKey('pocket_tab_activity')), findsOneWidget);
      expect(find.byKey(const ValueKey('pocket_tab_members')), findsOneWidget);

      // Verify Cash Flow Summary in History tab
      expect(find.text('Pocket Balance'), findsOneWidget);
      expect(find.textContaining('Inflow (+)'), findsOneWidget);
      expect(find.textContaining('Outflow (-)'), findsOneWidget);

      // Verify transaction appears in pocket history
      expect(find.text('Morning Coffee'), findsOneWidget);
      expect(find.text('-Rp 35,000'), findsWidgets);

      // Switch to Subpockets tab
      await tester.tap(find.byKey(const ValueKey('pocket_tab_subpockets')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verify "New Envelope" action button exists
      expect(find.byKey(const ValueKey('add_subpocket_button')), findsOneWidget);

      // Switch to Members tab
      await tester.tap(find.byKey(const ValueKey('pocket_tab_members')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verify "Invite Member" action button and active collaborators header
      expect(find.byKey(const ValueKey('invite_collaborator_button')), findsOneWidget);
      expect(find.textContaining('Active Collaborators'), findsOneWidget);
    });
  });
}
