import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_financial_obligation_repository.dart';
import 'package:peggy/data/models/financial_obligation.dart';
import 'package:peggy/data/models/recurring_transaction.dart';
import 'package:peggy/domain/services/financial_obligation_service.dart';
import 'package:peggy/domain/services/notification_preferences_service.dart';
import 'package:peggy/domain/services/notification_service.dart';
import 'package:peggy/domain/services/scheduler_service.dart';
import 'package:peggy/domain/services/snooze_digest_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(envString: 'API_BASE_URL=http://localhost:8080\n');
  });

  late AppDatabase appDatabase;
  late LocalFinancialObligationRepository obligationRepo;
  late FinancialObligationService obligationService;
  late SchedulerService scheduler;
  late NotificationService notificationService;
  late NotificationPreferencesService prefsService;
  late SnoozeDigestService digestService;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(envString: 'API_BASE_URL=http://localhost:8080\n');
    appDatabase = AppDatabase();
    await appDatabase.initInMemory();
  });

  tearDownAll(() async {
    await appDatabase.close();
  });

  group('SnoozeDigestService Unit & Integration Tests', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final db = await appDatabase.database;
      await db.delete('local_financial_obligations');
      obligationRepo = LocalFinancialObligationRepository(appDatabase: appDatabase);
      obligationService = FinancialObligationService(repository: obligationRepo);
      obligationService.setExplicitUserId('digest-test-user');

      scheduler = SchedulerService();
      scheduler.clearRulesForTesting();

      notificationService = NotificationService();
      notificationService.clearLocalForTesting();

      prefsService = NotificationPreferencesService();
      await prefsService.load();

      TransactionService().clearAll();

      digestService = SnoozeDigestService(
        scheduler: scheduler,
        obligationService: obligationService,
        notificationService: notificationService,
        preferencesService: prefsService,
      );
    });


    test('generateDigest detects both recurring rules and obligations nearing snooze expiry', () async {
      final now = DateTime(2026, 10, 25, 8, 30);

      // 1. Snoozed recurring rule expiring in 4 hours (within 24h horizon)
      final rule1 = await scheduler.addRule(
        title: 'Spotify Family Subscription',
        amount: 86000,
        type: 'expense',
        category: 'entertainment',
        frequency: RecurringFrequency.monthly,
      );
      await scheduler.snoozeRule(rule1.id, now.add(const Duration(hours: 4)));

      // 2. Non-snoozed recurring rule (should NOT appear in digest)
      await scheduler.addRule(
        title: 'Gym Membership',
        amount: 350000,
        type: 'expense',
        category: 'fitness',
        frequency: RecurringFrequency.monthly,
      );

      // 3. Snoozed recurring rule snoozed 10 days in the future (outside 24h horizon)
      final rule3 = await scheduler.addRule(
        title: 'Cloud Storage Backup',
        amount: 45000,
        type: 'expense',
        category: 'tech',
        frequency: RecurringFrequency.monthly,
      );
      await scheduler.snoozeRule(rule3.id, now.add(const Duration(days: 10)));

      // 4. Snoozed financial obligation expiring today
      final ob1 = await obligationService.createObligation(
        title: 'Internet Indihome Fiber',
        type: ObligationType.recurringBill,
        direction: ObligationDirection.outflow,
        amount: 412500,
        dueDate: DateTime(2026, 10, 20),
        pocketId: 1,
      );
      await obligationService.snoozeObligation(ob1.id, DateTime(2026, 10, 25));

      // 5. Fulfilled obligation (should NOT appear in digest even if it had originalDueDate)
      final ob2 = await obligationService.createObligation(
        title: 'Water Utility PDAM',
        type: ObligationType.recurringBill,
        direction: ObligationDirection.outflow,
        amount: 120000,
        dueDate: DateTime(2026, 10, 20),
      );
      final snoozedOb2 = await obligationService.snoozeObligation(ob2.id, DateTime(2026, 10, 25));
      await obligationRepo.markFulfilled(snoozedOb2.id, 'dummy-tx-id', now);

      final summary = await digestService.generateDigest(asOf: now, horizonHours: 24);

      // Only rule1 and ob1 should be present!
      expect(summary.totalCount, 2);
      expect(summary.items.any((i) => i.title == 'Spotify Family Subscription'), isTrue);
      expect(summary.items.any((i) => i.title == 'Internet Indihome Fiber'), isTrue);
      expect(summary.items.any((i) => i.title == 'Gym Membership'), isFalse);
      expect(summary.items.any((i) => i.title == 'Cloud Storage Backup'), isFalse);
      expect(summary.items.any((i) => i.title == 'Water Utility PDAM'), isFalse);

      expect(summary.totalAmount, 86000 + 412500);
      expect(summary.formattedTotal, 'Rp 498.500');
    });

    test('shouldSendDailyMorningDigest enforces morning hour, enabled state, and deduplication', () async {
      // 1. At 6:00 AM (before morning hour 8:00 AM), should NOT send
      final earlyMorning = DateTime(2026, 10, 25, 6, 0);
      expect(await digestService.shouldSendDailyMorningDigest(asOf: earlyMorning), isFalse);

      // 2. At 8:30 AM, but no snoozed items exist yet -> should NOT send
      final morning = DateTime(2026, 10, 25, 8, 30);
      expect(await digestService.shouldSendDailyMorningDigest(asOf: morning), isFalse);

      // 3. Add a snoozed commitment expiring today
      final rule = await scheduler.addRule(
        title: 'Indosat Postpaid',
        amount: 150000,
        type: 'expense',
        category: 'utilities',
        frequency: RecurringFrequency.monthly,
      );
      await scheduler.snoozeRule(rule.id, morning.add(const Duration(hours: 2)));

      // Now at 8:30 AM, it should be eligible to send!
      expect(await digestService.shouldSendDailyMorningDigest(asOf: morning), isTrue);

      // 4. Dispatch the notification
      final notif = await digestService.dispatchDailyMorningDigestNotification(asOf: morning);
      expect(notif, isNotNull);
      expect(notif!.notificationType, 'SNOOZE_DIGEST');
      expect(notif.referenceType, 'SNOOZE_DIGEST');
      expect(notif.title, contains('Morning Snooze Digest'));
      expect(notif.content, contains('150.000'));

      // 5. Subsequent call on the same date should be deduplicated (return false)
      expect(await digestService.shouldSendDailyMorningDigest(asOf: morning), isFalse);
      final secondDispatch = await digestService.dispatchDailyMorningDigestNotification(asOf: morning);
      expect(secondDispatch, isNull);

      // 6. If disabled in preferences, should return false
      await prefsService.setSnoozeDigestEnabled(false);
      final nextDayMorning = DateTime(2026, 10, 26, 8, 30);
      expect(await digestService.shouldSendDailyMorningDigest(asOf: nextDayMorning), isFalse);
    });

    test('1-Tap "Execute Now" processes transaction to ledger, preserves cadence, and clears snooze', () async {
      final now = DateTime(2026, 10, 25, 8, 30);
      final rule = await scheduler.addRule(
        title: 'Netflix Premium 4K',
        amount: 186000,
        type: 'expense',
        category: 'entertainment',
        frequency: RecurringFrequency.monthly,
        nextExecutionDate: DateTime(2026, 10, 20),
      );
      await scheduler.snoozeRule(rule.id, now.add(const Duration(hours: 1)));

      final summary = await digestService.generateDigest(asOf: now);
      final digestItem = summary.items.firstWhere((i) => i.sourceId == rule.id);

      // 1-Tap Execute Now
      await digestService.executeCommitmentNow(digestItem, bypassAuth: true);

      // Check transaction was logged
      final txs = TransactionService().getAllTransactions();
      expect(txs.length, 1);
      expect(txs.first.title, 'Netflix Premium 4K');
      expect(txs.first.amount, 186000);

      // Check scheduler rule: snooze cleared, next execution moved forward to Nov 2026
      await scheduler.loadRules();
      final updatedRule = scheduler.rules.firstWhere((r) => r.id == rule.id);
      expect(updatedRule.isSnoozed, isFalse);
      expect(updatedRule.snoozedUntil, isNull);
      expect(updatedRule.nextExecutionDate.isAfter(now), isTrue);
    });

    test('1-Tap "Re-Snooze +3 Days" extends snooze without corrupting base cadence', () async {
      final now = DateTime(2026, 10, 25, 8, 30);
      final rule = await scheduler.addRule(
        title: 'Electricity Token PLN',
        amount: 250000,
        type: 'expense',
        category: 'utilities',
        frequency: RecurringFrequency.monthly,
        nextExecutionDate: DateTime(2026, 10, 20),
      );
      final initialSnooze = DateTime(2026, 10, 25, 12, 0);
      await scheduler.snoozeRule(rule.id, initialSnooze);

      final summary = await digestService.generateDigest(asOf: now);
      final digestItem = summary.items.firstWhere((i) => i.sourceId == rule.id);

      // 1-Tap Re-Snooze +3 Days
      final newSnoozeDate = await digestService.resnoozeCommitmentPlus3Days(digestItem);
      expect(newSnoozeDate.isAfter(initialSnooze), isTrue);

      await scheduler.loadRules();
      final updatedRule = scheduler.rules.firstWhere((r) => r.id == rule.id);
      expect(updatedRule.isSnoozed, isTrue);
      expect(updatedRule.snoozedUntil, newSnoozeDate);
      expect(updatedRule.nextExecutionDate, DateTime(2026, 10, 20)); // Base cadence preserved
    });

    test('1-Tap "Skip Cycle" skips recurring cycle without debiting money', () async {
      final now = DateTime(2026, 10, 25, 8, 30);
      final rule = await scheduler.addRule(
        title: 'Gym Membership Gold',
        amount: 450000,
        type: 'expense',
        category: 'fitness',
        frequency: RecurringFrequency.monthly,
        nextExecutionDate: DateTime(2026, 10, 20),
      );
      await scheduler.snoozeRule(rule.id, DateTime(2026, 10, 25, 10, 0));

      final summary = await digestService.generateDigest(asOf: now);
      final digestItem = summary.items.firstWhere((i) => i.sourceId == rule.id);

      // 1-Tap Skip Cycle
      await digestService.skipCommitmentCycle(digestItem);

      // Zero transactions created!
      expect(TransactionService().getAllTransactions().isEmpty, isTrue);

      // Snooze cleared, next execution moved to next month
      await scheduler.loadRules();
      final updatedRule = scheduler.rules.firstWhere((r) => r.id == rule.id);
      expect(updatedRule.isSnoozed, isFalse);
      expect(updatedRule.snoozedUntil, isNull);
      expect(updatedRule.nextExecutionDate.isAfter(now), isTrue);
      expect(updatedRule.lastSkippedDate, isNotNull);
    });

    test('1-Tap Actions work identically on Calendar Financial Obligations', () async {
      final ob = await obligationService.createObligation(
        title: 'Credit Card Minimum Due',
        type: ObligationType.creditCardDue,
        direction: ObligationDirection.outflow,
        amount: 1500000,
        dueDate: DateTime(2026, 10, 20),
        pocketId: 1,
      );
      await obligationService.snoozeObligation(ob.id, DateTime(2026, 10, 25));

      final summary = await digestService.generateDigest(asOf: DateTime(2026, 10, 25, 8, 0));
      final item = summary.items.firstWhere((i) => i.sourceId == ob.id);

      // Re-Snooze +3 Days on obligation
      final postponed = await digestService.resnoozeCommitmentPlus3Days(item);
      final updatedOb = await obligationService.getObligationById(ob.id);
      expect(updatedOb!.status, ObligationStatus.snoozed);
      expect(updatedOb.dueDate, contains(postponed.day.toString().padLeft(2, '0')));

      // Skip on obligation
      await digestService.skipCommitmentCycle(item);
      final skippedOb = await obligationService.getObligationById(ob.id);
      expect(skippedOb!.status, ObligationStatus.skipped);
    });
  });
}
