import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:peggy/domain/services/notification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://localhost:8080\n');
  });

  setUp(() {
    NotificationService().clearLocalForTesting();
  });

  group('NotificationService In-App Dispatch Tests', () {
    test('dispatchRecurringNotification creates unread transaction notification', () async {
      final service = NotificationService();
      final item = service.dispatchRecurringNotification(
        title: 'Electricity Token',
        amount: 200000,
        type: 'expense',
      );

      expect(item.category, 'TRANSACTION');
      expect(item.isRead, isFalse);
      expect(item.content, contains('Electricity Token'));

      final list = await service.getNotifications(category: 'TRANSACTION');
      expect(list.any((n) => n.id == item.id), isTrue);

      final unread = await service.getUnreadCount();
      expect(unread.unreadCount, greaterThanOrEqualTo(1));
    });

    test('dispatchBudgetAlert creates unread budget alert and supports markAsRead', () async {
      final service = NotificationService();
      final alert = service.dispatchBudgetAlert(
        title: 'Budget Alert: Dining',
        message: 'You have spent Rp 1,800,000 of your Rp 2,000,000 budget (90%).',
      );

      expect(alert.category, 'BUDGET');
      expect(alert.isRead, isFalse);

      final beforeRead = await service.getNotifications(category: 'BUDGET');
      expect(beforeRead.first.isRead, isFalse);

      await service.markAsRead(alert.id);
      final afterRead = await service.getNotifications(category: 'BUDGET');
      expect(afterRead.first.isRead, isTrue);
    });

    test('markAllAsRead marks all local notifications read', () async {
      final service = NotificationService();
      service.dispatchRecurringNotification(title: 'Item 1', amount: 10000, type: 'expense');
      service.dispatchBudgetAlert(title: 'Alert 2', message: 'Warning');

      await service.markAllAsRead();
      final unread = await service.getUnreadCount();
      expect(unread.unreadCount, 0);
    });
  });
}
