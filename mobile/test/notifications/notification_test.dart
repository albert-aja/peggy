import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/notification_model.dart';
import 'package:peggy/presentation/providers/notification_provider.dart';
import 'package:peggy/presentation/screens/notification_screen.dart';
import 'package:peggy/presentation/widgets/notification_bell_button.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(
      envString:
          'SUPABASE_URL=https://placeholder.supabase.co\nSUPABASE_ANON_KEY=placeholder-anon-key\nAPI_BASE_URL=http://localhost:8080\n',
    );
  });

  group('Notification Model Tests', () {
    test('NotificationItem deserializes correctly from backend JSON', () {
      final json = {
        'id': 42,
        'userId': 1001,
        'title': 'New Pocket Invitation',
        'content': 'Alice invited you to collaborate in Vacation Pocket.',
        'isRead': false,
        'isSeen': false,
        'notificationType': 'POCKET_INVITATION',
        'category': 'POCKET',
        'priority': 'HIGH',
        'referenceType': 'POCKET',
        'referenceId': 88,
        'createTime': '2026-10-15T10:00:00Z',
      };

      final item = NotificationItem.fromJson(json);

      expect(item.id, 42);
      expect(item.userId, 1001);
      expect(item.title, 'New Pocket Invitation');
      expect(item.content, contains('Vacation Pocket'));
      expect(item.isRead, isFalse);
      expect(item.category, 'POCKET');
      expect(item.priority, 'HIGH');
      expect(item.referenceType, 'POCKET');
      expect(item.referenceId, 88);
      expect(item.timeAgo, isNotEmpty);
    });

    test('NotificationUnreadCount deserializes correctly', () {
      final json = {'unreadCount': 5, 'unseenCount': 2};
      final summary = NotificationUnreadCount.fromJson(json);

      expect(summary.unreadCount, 5);
      expect(summary.unseenCount, 2);
    });

    test('Relative timeAgo formatting handles recent times', () {
      final justNow = NotificationItem(
        id: 1,
        userId: 1,
        title: 'Recent',
        content: '',
        createTime: DateTime.now().subtract(const Duration(seconds: 15)),
      );
      expect(justNow.timeAgo, 'Just now');

      final minutesAgo = NotificationItem(
        id: 2,
        userId: 1,
        title: 'Minutes',
        content: '',
        createTime: DateTime.now().subtract(const Duration(minutes: 10)),
      );
      expect(minutesAgo.timeAgo, '10m ago');

      final hoursAgo = NotificationItem(
        id: 3,
        userId: 1,
        title: 'Hours',
        content: '',
        createTime: DateTime.now().subtract(const Duration(hours: 3)),
      );
      expect(hoursAgo.timeAgo, '3h ago');
    });
  });

  group('NotificationProvider Logic Tests', () {
    test('Category filtering and unread count calculations work correctly', () {
      final provider = NotificationProvider();

      // Verify initial state
      expect(provider.selectedCategory, 'ALL');
      expect(provider.unreadCount, 0);

      provider.setCategory('BUDGET');
      expect(provider.selectedCategory, 'BUDGET');
    });

    test(
      'Session dismissal hides notification and undo restores it without deleting it',
      () {
        final provider = NotificationProvider();
        final item = NotificationItem(
          id: 15,
          userId: 1,
          title: 'Budget alert',
          content: 'Details',
          createTime: DateTime.now(),
        );
        provider.setNotificationsForTesting([item]);

        provider.dismissForSession(item);
        expect(provider.filteredNotifications, isEmpty);
        expect(provider.unreadCount, 1);

        provider.undoSessionDismiss(item.id);
        expect(provider.filteredNotifications, [item]);
        expect(provider.unreadCount, 1);

        provider.dismissForSession(item);
        expect(provider.notifications, isEmpty);
        expect(provider.unreadCount, 1);
      },
    );
  });

  group('NotificationBellButton Widget Tests', () {
    testWidgets('Renders bell icon without badge when unread count is 0', (
      tester,
    ) async {
      final provider = NotificationProvider();

      await tester.pumpWidget(
        ChangeNotifierProvider<NotificationProvider>.value(
          value: provider,
          child: const MaterialApp(
            home: Scaffold(
              appBar: PreferredSize(
                preferredSize: Size.fromHeight(56),
                child: Row(children: [NotificationBellButton()]),
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      expect(find.byType(NotificationBellButton), findsOneWidget);
      expect(find.byIcon(Icons.notifications_none_outlined), findsOneWidget);
      expect(find.text('1'), findsNothing);
    });

    testWidgets('Renders bell badge when unread count > 0', (tester) async {
      final provider = NotificationProvider();
      provider.setNotificationsForTesting([
        NotificationItem(
          id: 1,
          userId: 1,
          title: 'Unread Alert',
          content: 'Details',
          isRead: false,
          createTime: DateTime.now(),
        ),
      ]);

      await tester.pumpWidget(
        ChangeNotifierProvider<NotificationProvider>.value(
          value: provider,
          child: const MaterialApp(
            home: Scaffold(
              appBar: PreferredSize(
                preferredSize: Size.fromHeight(56),
                child: Row(children: [NotificationBellButton()]),
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      expect(find.byIcon(Icons.notifications), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
    });
  });

  group('NotificationScreen Widget Tests', () {
    testWidgets('Renders AppBar, category filter bar, and empty state', (
      tester,
    ) async {
      final provider = NotificationProvider();

      await tester.pumpWidget(
        ChangeNotifierProvider<NotificationProvider>.value(
          value: provider,
          child: const MaterialApp(home: NotificationScreen(autoFetch: false)),
        ),
      );

      await tester.pump();

      // Check AppBar title
      expect(find.text('Notifications'), findsOneWidget);

      // Check Category filter pills
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Transfers'), findsOneWidget);
      expect(find.text('Budgets'), findsOneWidget);
      expect(find.text('Social & Pockets'), findsOneWidget);
      expect(find.text('System'), findsOneWidget);

      // Check empty state
      expect(find.text('All Caught Up!'), findsOneWidget);
    });

    testWidgets('Renders notification card when items exist', (tester) async {
      final provider = NotificationProvider();
      provider.setNotificationsForTesting([
        NotificationItem(
          id: 88,
          userId: 1,
          title: 'Budget Alert',
          content: 'You reached 80% of Food budget.',
          category: 'BUDGET',
          createTime: DateTime.now(),
        ),
      ]);

      await tester.pumpWidget(
        ChangeNotifierProvider<NotificationProvider>.value(
          value: provider,
          child: const MaterialApp(home: NotificationScreen(autoFetch: false)),
        ),
      );

      await tester.pump();

      expect(find.text('Budget Alert'), findsOneWidget);
      expect(find.text('You reached 80% of Food budget.'), findsOneWidget);
      expect(find.text('Check Budgets'), findsOneWidget);

      await tester.drag(
        find.byKey(const Key('notif_88')),
        const Offset(-500, 0),
      );
      await tester.pumpAndSettle();

      expect(find.text('Budget Alert'), findsNothing);
      expect(find.text('Notification dismissed'), findsOneWidget);
      expect(
        tester.widget<SnackBar>(find.byType(SnackBar)).behavior,
        SnackBarBehavior.floating,
      );
      expect(
        tester.widget<SnackBar>(find.byType(SnackBar)).duration,
        const Duration(seconds: 5),
      );

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      expect(find.text('Budget Alert'), findsOneWidget);
      expect(provider.notifications, hasLength(1));
    });
  });
}
