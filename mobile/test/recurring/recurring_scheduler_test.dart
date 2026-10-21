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
    test('addRule creates active rule and calculates next execution dates', () async {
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
    });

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

    test('executeScheduledTransactions creates transactions and emits notifications', () async {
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
      final executed = await scheduler.executeScheduledTransactions(bypassAuth: true);
      expect(executed, 1);

      // Verify rule's next execution date was advanced
      final updatedRule = scheduler.rules.firstWhere((r) => r.id == 'rule-due-1');
      expect(updatedRule.nextExecutionDate.isAfter(DateTime.now()), isTrue);

      // Verify notification was dispatched
      expect(notifService.localNotifications.isNotEmpty, isTrue);
      final notif = notifService.localNotifications.first;
      expect(notif.category, 'TRANSACTION');
      expect(notif.title, contains('Recurring'));
      expect(notif.content, contains('Spotify Premium'));
    });

    test('sendDueReminders emits reminder notifications for upcoming rules', () {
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
    });
  });
}
