import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:peggy/data/models/invite_candidate.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/shared_wallet.dart';
import 'package:peggy/domain/services/shared_wallet_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/shared_wallet_hub_screen.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(
      envString:
          'API_BASE_URL=http://localhost:8080\nSUPABASE_URL=http://localhost:54321\nSUPABASE_ANON_KEY=mock-key',
    );
  });

  group('SharedWallet Data Models', () {
    test('SharedWalletMember serialization and netBalance calculation', () {
      final member = SharedWalletMember(
        id: 'mem_1',
        userId: 10,
        displayName: 'Alice Cooper',
        email: 'alice@example.com',
        role: 'Admin',
        status: 'Active',
        totalContributed: 2000000.0,
        totalSpent: 800000.0,
        joinedAt: DateTime(2026, 1, 1),
      );

      expect(member.netBalance, 1200000.0);

      final json = member.toJson();
      final restored = SharedWalletMember.fromJson(json);

      expect(restored.displayName, 'Alice Cooper');
      expect(restored.role, 'Admin');
      expect(restored.totalContributed, 2000000.0);
      expect(restored.totalSpent, 800000.0);
    });

    test('SharedWallet JSON serialization & Pocket conversion', () {
      const wallet = SharedWallet(
        id: 'wallet_test_1',
        name: 'Shared Flat Expenses',
        type: PocketType.bank,
        balance: 3500000.0,
        currency: 'IDR',
        monthlySpendingLimit: 5000000.0,
        currentMonthSpent: 1500000.0,
        approvalRule: SharedWalletApprovalRule(
          requiresApproval: true,
          thresholdAmount: 750000.0,
        ),
      );

      expect(wallet.hasSpendingLimit, isTrue);
      expect(wallet.spendingLimitProgress, 0.3);
      expect(wallet.isOverSpendingLimit, isFalse);

      final pocket = wallet.toPocket();
      expect(pocket.name, 'Shared Flat Expenses');
      expect(pocket.isShared, isTrue);

      final json = wallet.toJson();
      final fromJson = SharedWallet.fromJson(json);
      expect(fromJson.name, 'Shared Flat Expenses');
      expect(fromJson.approvalRule.requiresApproval, isTrue);
      expect(fromJson.approvalRule.thresholdAmount, 750000.0);
    });
  });

  group('SharedWalletService Operations', () {
    late SharedWalletService service;

    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
      service = SharedWalletService();
    });

    test('getSharedWallets loads initial default pools', () async {
      final list = await service.getSharedWallets(forceRefresh: true);
      expect(list.length, greaterThanOrEqualTo(2));

      final names = list.map((w) => w.name).toList();
      expect(names.any((n) => n.contains('Household')), isTrue);
      expect(names.any((n) => n.contains('Bali Trip')), isTrue);
    });

    test('createSharedWallet creates and persists new pool', () async {
      final created = await service.createSharedWallet(
        name: 'Weekend Roadtrip',
        type: PocketType.cash,
        initialBalance: 500000.0,
        monthlyLimit: 2000000.0,
        invitees: [
          InviteCandidate(userId: 101, displayName: 'Charlie', userCode: 'US-101'),
        ],
      );

      expect(created.name, 'Weekend Roadtrip');
      expect(created.balance, 500000.0);
      expect(created.members.length, 2); // Owner + Charlie

      final retrieved = await service.getSharedWalletById(created.id);
      expect(retrieved, isNotNull);
      expect(retrieved!.name, 'Weekend Roadtrip');
    });

    test('recordContribution increases balance and logs activity', () async {
      final wallets = await service.getSharedWallets();
      final target = wallets.first;
      final initialBalance = target.balance;

      await service.recordContribution(
        walletId: target.id,
        amount: 250000.0,
        note: 'Weekly Grocery Deposit',
      );

      final updated = await service.getSharedWalletById(target.id);
      expect(updated!.balance, initialBalance + 250000.0);
      expect(updated.recentActivities.first.type, 'deposit');
      expect(updated.recentActivities.first.amount, 250000.0);
    });

    test('recordSharedExpense decreases balance and increases spent amount', () async {
      final wallets = await service.getSharedWallets();
      final target = wallets.first;
      final initialBalance = target.balance;
      final initialSpent = target.currentMonthSpent;

      await service.recordSharedExpense(
        walletId: target.id,
        amount: 150000.0,
        title: 'Electricity Bill',
      );

      final updated = await service.getSharedWalletById(target.id);
      expect(updated!.balance, initialBalance - 150000.0);
      expect(updated.currentMonthSpent, initialSpent + 150000.0);
      expect(updated.recentActivities.first.type, 'expense');
    });

    test('updateSpendingLimit and updateApprovalRule update constraints', () async {
      final wallets = await service.getSharedWallets();
      final target = wallets.first;

      await service.updateSpendingLimit(walletId: target.id, limit: 9500000.0);
      var updated = await service.getSharedWalletById(target.id);
      expect(updated!.monthlySpendingLimit, 9500000.0);

      await service.updateApprovalRule(
        walletId: target.id,
        rule: const SharedWalletApprovalRule(requiresApproval: true, thresholdAmount: 2000000.0),
      );
      updated = await service.getSharedWalletById(target.id);
      expect(updated!.approvalRule.requiresApproval, isTrue);
      expect(updated.approvalRule.thresholdAmount, 2000000.0);
    });

    test('addMember and removeMember manage collaborators list', () async {
      final wallets = await service.getSharedWallets();
      final target = wallets.first;
      final initialCount = target.members.length;

      final newGuy = InviteCandidate(userId: 999, displayName: 'Tom Hanks', userCode: 'US-999');
      await service.addMember(walletId: target.id, candidate: newGuy, role: 'Member');

      var updated = await service.getSharedWalletById(target.id);
      expect(updated!.members.length, initialCount + 1);

      final addedMember = updated.members.firstWhere((m) => m.displayName == 'Tom Hanks');
      await service.removeMember(walletId: target.id, memberId: addedMember.id);

      updated = await service.getSharedWalletById(target.id);
      expect(updated!.members.length, initialCount);
    });
  });

  group('SharedWalletHubScreen Widget Tests', () {
    Widget createTestWidget() {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<ThemeProvider>.value(value: ThemeProvider()),
        ],
        child: const MaterialApp(
          home: SharedWalletHubScreen(),
        ),
      );
    }

    testWidgets('mounts and renders tabs, hero banner, and wallet cards', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Shared Wallets'), findsOneWidget);
      expect(find.text('Total Pooled Funds'), findsOneWidget);
      expect(find.text('Active Shared Pools'), findsOneWidget);
      expect(find.text('Wallets'), findsOneWidget);
      expect(find.text('Settlements'), findsOneWidget);
      expect(find.text('Activity Stream'), findsOneWidget);
      expect(find.text('New Shared Wallet'), findsOneWidget);
    });

    testWidgets('switching to Settlements and Activity Stream tabs renders content', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Switch to Settlements tab
      await tester.tap(find.text('Settlements'));
      await tester.pumpAndSettle();

      expect(find.text('Member Contributions & Outflow Fair Share'), findsOneWidget);

      // Switch to Activity Stream tab
      await tester.tap(find.text('Activity Stream'));
      await tester.pumpAndSettle();

      expect(find.byType(ListView), findsWidgets);
    });
  });
}
