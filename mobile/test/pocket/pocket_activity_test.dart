import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/pocket_activity.dart';
import 'package:peggy/presentation/widgets/pocket_activity_feed_view.dart';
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

  group('Pocket Activity & Chat Model Tests', () {
    test('PocketActivity deserializes correctly with reactions and comments', () {
      final json = {
        'id': 101,
        'pocketId': 55,
        'actorUserId': 12,
        'actorName': 'Budi Santoso',
        'actorUserCode': 'US-BUDI12',
        'actorAvatarUrl': 'https://example.com/avatar.jpg',
        'eventType': 'CHAT_MESSAGE',
        'content': 'Hey everyone, I just contributed Rp 500.000 for groceries!',
        'entityType': 'POCKET',
        'entityId': 55,
        'createdAt': '2026-10-15T12:00:00Z',
        'reactions': [
          {
            'reactionType': '👍',
            'count': 3,
            'userReacted': true,
          },
          {
            'reactionType': '❤️',
            'count': 1,
            'userReacted': false,
          }
        ],
        'comments': [
          {
            'id': 201,
            'activityId': 101,
            'authorUserId': 14,
            'authorName': 'Siti Aminah',
            'authorUserCode': 'US-SITI14',
            'content': 'Awesome, thank you!',
            'createdAt': '2026-10-15T12:05:00Z',
          }
        ],
      };

      final activity = PocketActivity.fromJson(json);

      expect(activity.id, 101);
      expect(activity.pocketId, 55);
      expect(activity.actorUserId, 12);
      expect(activity.actorName, 'Budi Santoso');
      expect(activity.actorUserCode, 'US-BUDI12');
      expect(activity.content, contains('Rp 500.000'));
      expect(activity.reactions.length, 2);
      expect(activity.reactions.first.reactionType, '👍');
      expect(activity.reactions.first.count, 3);
      expect(activity.reactions.first.userReacted, isTrue);
      expect(activity.comments.length, 1);
      expect(activity.comments.first.authorName, 'Siti Aminah');
      expect(activity.comments.first.content, 'Awesome, thank you!');
    });

    test('PocketActivity copyWith updates comments and reactions', () {
      final activity = PocketActivity(
        id: 10,
        pocketId: 2,
        actorUserId: 1,
        actorName: 'Alice',
        actorUserCode: 'US-01',
        eventType: 'CHAT_MESSAGE',
        content: 'Hi',
        createdAt: DateTime.now(),
      );

      final updated = activity.copyWith(
        content: 'Hello World',
        reactions: [
          const ActivityReaction(reactionType: '🔥', count: 5, userReacted: true),
        ],
      );

      expect(updated.content, 'Hello World');
      expect(updated.reactions.length, 1);
      expect(updated.reactions.first.reactionType, '🔥');
      expect(updated.reactions.first.count, 5);
      expect(updated.reactions.first.userReacted, isTrue);
    });
  });

  group('PocketActivityFeedView Widget Tests', () {
    testWidgets('Renders empty state cleanly when autoFetch is false', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PocketActivityFeedView(
              pocketId: 99,
              autoFetch: false,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(PocketActivityFeedView), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('No activity yet'), findsOneWidget);
      expect(find.text('Messages, allocations, and member events will appear here.'), findsOneWidget);
    });

    testWidgets('Input field accepts text and send button exists', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PocketActivityFeedView(
              pocketId: 99,
              autoFetch: false,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final input = find.byType(TextField);
      await tester.enterText(input, 'Hello pocket members!');
      expect(find.text('Hello pocket members!'), findsOneWidget);

      final sendButton = find.byIcon(Icons.send_rounded);
      expect(sendButton, findsOneWidget);
    });
  });
}
