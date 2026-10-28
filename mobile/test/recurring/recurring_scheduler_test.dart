import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:peggy/data/models/recurring_transaction.dart';
import 'package:peggy/domain/services/scheduler_service.dart';
import 'package:peggy/domain/services/notification_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(envString: 'API_BASE_URL=http://localhost:8080\n');
  });

  setUp(() {
    SchedulerService().clearRulesForTesting();
    NotificationService().clearLocalForTesting();
    TransactionService().clearAll();
  });

  group('SchedulerService & Recurring Transactions', () {
    test(
      'account rules remain separate from guest and other accounts',
      () async {
        FlutterSecureStorage.setMockInitialValues({});
        final scheduler = SchedulerService();
        String? scope;
        scheduler.clearRulesForTesting(scopeProvider: () => scope);
        Future<void> add(String title) => scheduler.addRule(
          title: title,
          amount: 10,
          type: 'expense',
          category: 'food',
          frequency: RecurringFrequency.monthly,
          isActive: false,
          pocketId: 7,
          currency: 'USD',
        );
        await add('Guest');
        scope = 'account-a';
        expect(scheduler.rules, isEmpty);
        expect(scheduler.getDueRulesCount(), 0);
        expect(scheduler.sendDueReminders(), 0);
        await scheduler.loadRules();
        expect(scheduler.rules, isEmpty);
        await add('Account A');
        scope = 'account-b';
        await scheduler.loadRules();
        expect(scheduler.rules, isEmpty);
        await add('Account B');
        scope = 'account-a';
        await scheduler.loadRules();
        expect(scheduler.rules.single.title, 'Account A');
        expect(scheduler.rules.single.pocketId, 7);
        expect(scheduler.rules.single.currency, 'USD');
        expect(scheduler.rules.single.isActive, isFalse);
        scope = null;
        await scheduler.loadRules();
        expect(scheduler.rules.single.title, 'Guest');
      },
    );

    test(
      'corrupt recurring data reports failure and can recover on retry',
      () async {
        FlutterSecureStorage.setMockInitialValues({
          'recurring_transactions_v1_corrupt': '{invalid',
        });
        String? scope;
        final scheduler = SchedulerService();
        scheduler.clearRulesForTesting(scopeProvider: () => scope);
        scope = 'corrupt';
        await expectLater(scheduler.loadRules(), throwsFormatException);
        expect(scheduler.rules, isEmpty);
        await const FlutterSecureStorage().write(
          key: 'recurring_transactions_v1_corrupt',
          value: '[]',
        );
        await scheduler.loadRules();
        expect(scheduler.rules, isEmpty);
      },
    );

    test(
      'funding metadata survives copy and serialization; legacy stays unlinked',
      () {
        final rule = RecurringTransaction(
          id: 'draft',
          title: 'Reviewed',
          amount: 10,
          type: 'expense',
          category: 'food',
          frequency: RecurringFrequency.monthly,
          startDate: DateTime(2026),
          nextExecutionDate: DateTime(2026, 2),
          pocketId: 7,
          currency: 'USD',
          isActive: false,
        );
        final restored = RecurringTransaction.fromJson(
          rule.copyWith(description: 'Reviewed draft').toJson(),
        );
        expect(restored.pocketId, 7);
        expect(restored.currency, 'USD');
        expect(restored.isActive, isFalse);
        final legacyJson = rule.toJson()
          ..remove('pocket_id')
          ..remove('currency');
        final legacy = RecurringTransaction.fromJson(legacyJson);
        expect(legacy.pocketId, isNull);
        expect(legacy.currency, isNull);
      },
    );

    test(
      'addRule creates active rule and calculates next execution dates',
      () async {
        final scheduler = SchedulerService();
        final rule = await scheduler.addRule(
          title: 'Netflix Subscription',
          amount: 186000,
          type: 'expense',
          category: 'entertainment',
          frequency: RecurringFrequency.monthly,
        );

        expect(rule.title, 'Netflix Subscription');
        expect(rule.amount, 186000);
        expect(rule.isActive, isTrue);
        expect(rule.frequency, RecurringFrequency.monthly);

        // Verify computeNextDate adds 1 month
        final nextDate = rule.computeNextDate();
        expect(nextDate.isAfter(rule.startDate), isTrue);
      },
    );

    test('toggleRuleActive flips active state', () async {
      final scheduler = SchedulerService();
      final rule = await scheduler.addRule(
        title: 'Gym Membership',
        amount: 500000,
        type: 'expense',
        category: 'fitness',
        frequency: RecurringFrequency.monthly,
      );

      expect(rule.isActive, isTrue);

      await scheduler.toggleRuleActive(rule.id);
      final updated = scheduler.rules.firstWhere((r) => r.id == rule.id);
      expect(updated.isActive, isFalse);

      await scheduler.toggleRuleActive(rule.id);
      final reactivated = scheduler.rules.firstWhere((r) => r.id == rule.id);
      expect(reactivated.isActive, isTrue);
    });

    test(
      'executeScheduledTransactions creates transactions and emits notifications',
      () async {
        final scheduler = SchedulerService();
        final notifService = NotificationService();

        // Create a due rule (next execution in the past)
        final pastDate = DateTime.now().subtract(const Duration(days: 2));
        final rule = RecurringTransaction(
          id: 'rule-due-1',
          title: 'Spotify Premium',
          amount: 54990,
          type: 'expense',
          category: 'entertainment',
          frequency: RecurringFrequency.monthly,
          startDate: pastDate,
          nextExecutionDate: pastDate,
        );

        scheduler.addRuleForTesting(rule);
        expect(scheduler.getDueRulesCount(), 1);

        // Execute with bypassAuth = true for testing
        final executed = await scheduler.executeScheduledTransactions(
          bypassAuth: true,
        );
        expect(executed, 1);

        // Verify rule's next execution date was advanced
        final updatedRule = scheduler.rules.firstWhere(
          (r) => r.id == 'rule-due-1',
        );
        expect(updatedRule.nextExecutionDate.isAfter(DateTime.now()), isTrue);

        // Verify notification was dispatched
        expect(notifService.localNotifications.isNotEmpty, isTrue);
        final notif = notifService.localNotifications.first;
        expect(notif.category, 'TRANSACTION');
        expect(notif.title, contains('Recurring'));
        expect(notif.content, contains('Spotify Premium'));
      },
    );

    test(
      'sendDueReminders emits reminder notifications for upcoming rules',
      () {
        final scheduler = SchedulerService();
        final notifService = NotificationService();

        // Rule due in 6 hours (within 24 hours threshold)
        final soonDate = DateTime.now().add(const Duration(hours: 6));
        final upcomingRule = RecurringTransaction(
          id: 'rule-upcoming',
          title: 'Internet Fiber Bill',
          amount: 450000,
          type: 'expense',
          category: 'utilities',
          frequency: RecurringFrequency.monthly,
          startDate: DateTime.now(),
          nextExecutionDate: soonDate,
        );

        scheduler.addRuleForTesting(upcomingRule);
        final count = scheduler.sendDueReminders();
        expect(count, 1);

        expect(notifService.localNotifications.isNotEmpty, isTrue);
        final notif = notifService.localNotifications.first;
        expect(notif.notificationType, 'REMINDER');
        expect(notif.content, contains('Internet Fiber Bill'));
      },
    );

    test(
      'snoozeRule postpones execution and prevents premature triggering',
      () async {
        final scheduler = SchedulerService();

        // Rule originally due 2 days ago
        final pastDate = DateTime.now().subtract(const Duration(days: 2));
        final rule = RecurringTransaction(
          id: 'rule-snooze-test',
          title: 'Electricity Token',
          amount: 250000,
          type: 'expense',
          category: 'utilities',
          frequency: RecurringFrequency.monthly,
          startDate: pastDate,
          nextExecutionDate: pastDate,
        );

        scheduler.addRuleForTesting(rule);
        expect(scheduler.getDueRulesCount(), 1);

        // Snooze by 3 days into future
        final futureSnooze = DateTime.now().add(const Duration(days: 3));
        final snoozed = await scheduler.snoozeRule(
          'rule-snooze-test',
          futureSnooze,
        );

        expect(snoozed.isSnoozed, isTrue);
        expect(snoozed.snoozedUntil, futureSnooze);
        expect(snoozed.effectiveNextExecutionDate, futureSnooze);
        expect(snoozed.nextExecutionDate, pastDate); // Cadence base preserved

        // Now rule should NOT be due!
        expect(scheduler.getDueRulesCount(), 0);

        // Executing should create 0 transactions
        final executed = await scheduler.executeScheduledTransactions(
          bypassAuth: true,
        );
        expect(executed, 0);

        // Unsnooze restores due state
        final unsnoozed = await scheduler.unsnoozeRule('rule-snooze-test');
        expect(unsnoozed.isSnoozed, isFalse);
        expect(scheduler.getDueRulesCount(), 1);
      },
    );

    test(
      'skipRuleOccurrence advances cycle without creating transaction',
      () async {
        final scheduler = SchedulerService();
        final txService = TransactionService();

        final baseDate = DateTime(2026, 10, 15);
        final rule = RecurringTransaction(
          id: 'rule-skip-test',
          title: 'Water Utility PDAM',
          amount: 120000,
          type: 'expense',
          category: 'utilities',
          frequency: RecurringFrequency.monthly,
          startDate: baseDate,
          nextExecutionDate: baseDate,
        );

        scheduler.addRuleForTesting(rule);

        final initialTxCount = txService.getAllTransactions().length;

        // Skip the current occurrence
        final updated = await scheduler.skipRuleOccurrence('rule-skip-test');

        expect(updated.isActive, isTrue); // Overarching rule remains active
        expect(updated.lastSkippedDate, isNotNull);
        expect(updated.nextExecutionDate.isAfter(DateTime.now()), isTrue);
        // Ensure zero transactions were written to ledger
        expect(txService.getAllTransactions().length, initialTxCount);
      },
    );
  });
}
