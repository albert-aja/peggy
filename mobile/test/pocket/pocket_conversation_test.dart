import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/conversation.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/presentation/widgets/conversation_reaction_bar.dart';
import 'package:peggy/presentation/widgets/conversation_comment_card.dart';
import 'package:peggy/presentation/widgets/mention_autocomplete_input.dart';
import 'package:peggy/presentation/widgets/pocket_discussion_view.dart';
import 'package:peggy/presentation/widgets/transaction_conversation_sheet.dart';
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

  group('Pocket Conversation Model Tests', () {
    test('Conversation and ConversationComment deserializes correctly with reactions, replies, and mentions', () {
      final json = {
        'targetType': 'TRANSACTION',
        'targetId': 55,
        'pocketId': 10,
        'totalCommentsCount': 2,
        'reactions': [
          {'reactionType': '👍', 'count': 4, 'userReacted': true},
          {'reactionType': '❤️', 'count': 2, 'userReacted': false},
        ],
        'comments': [
          {
            'id': 101,
            'targetType': 'TRANSACTION',
            'targetId': 55,
            'pocketId': 10,
            'authorUserId': 1,
            'authorName': 'Alice',
            'authorUserCode': 'US-01',
            'content': 'Why was this expense so high? @Bob can you verify?',
            'deleted': false,
            'createdAt': '2026-10-15T12:00:00Z',
            'reactions': [
              {'reactionType': '👍', 'count': 1, 'userReacted': true}
            ],
            'mentions': [
              {'userId': 2, 'username': '@Bob', 'startIndex': 29, 'endIndex': 33}
            ],
            'repliesCount': 1,
            'replies': [
              {
                'id': 102,
                'targetType': 'TRANSACTION',
                'targetId': 55,
                'pocketId': 10,
                'parentId': 101,
                'authorUserId': 2,
                'authorName': 'Bob',
                'authorUserCode': 'US-02',
                'content': 'This included the monthly supply restock.',
                'deleted': false,
                'createdAt': '2026-10-15T12:05:00Z',
                'reactions': [],
                'mentions': [],
                'replies': [],
                'repliesCount': 0,
              }
            ],
          }
        ],
      };

      final conv = Conversation.fromJson(json);

      expect(conv.targetType, 'TRANSACTION');
      expect(conv.targetId, 55);
      expect(conv.pocketId, 10);
      expect(conv.reactions.length, 2);
      expect(conv.reactions.first.reactionType, '👍');
      expect(conv.reactions.first.count, 4);
      assertTrue(conv.reactions.first.userReacted);

      expect(conv.comments.length, 1);
      final c1 = conv.comments.first;
      expect(c1.id, 101);
      expect(c1.authorName, 'Alice');
      expect(c1.mentions.length, 1);
      expect(c1.mentions.first.username, '@Bob');

      expect(c1.replies.length, 1);
      final reply = c1.replies.first;
      expect(reply.id, 102);
      expect(reply.parentId, 101);
      expect(reply.authorName, 'Bob');
      expect(reply.content, contains('monthly supply restock'));
    });

    test('Deleted comment is flagged correctly', () {
      final json = {
        'id': 200,
        'targetType': 'TRANSACTION',
        'targetId': 55,
        'authorUserId': 1,
        'authorName': 'Alice',
        'content': '[Comment deleted]',
        'deleted': true,
        'createdAt': '2026-10-15T10:00:00Z',
      };

      final comment = ConversationComment.fromJson(json);
      assertTrue(comment.isDeleted);
      assertEquals(comment.content, '[Comment deleted]');
    });
  });

  group('ConversationReactionBar Widget Tests', () {
    testWidgets('Renders 👍, ❤️, 😂, 👀 reaction chips and handles toggling', (tester) async {
      String? toggledEmoji;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ConversationReactionBar(
              reactions: const [
                ReactionSummary(reactionType: '👍', count: 3, userReacted: true),
                ReactionSummary(reactionType: '❤️', count: 1, userReacted: false),
              ],
              onToggleReaction: (emoji) {
                toggledEmoji = emoji;
              },
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('👍'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('❤️'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('😂'), findsOneWidget);
      expect(find.text('👀'), findsOneWidget);

      // Tap on 😂
      await tester.tap(find.text('😂'));
      await tester.pumpAndSettle();

      expect(toggledEmoji, '😂');
    });
  });

  group('MentionAutocompleteInput Widget Tests', () {
    testWidgets('Typing @ displays eligible pocket members for mention', (tester) async {
      final controller = TextEditingController();
      final members = [
        const PocketMemberCandidate(userId: 1, name: 'Alice', userCode: 'US-01', role: 'Owner', isOwner: true),
        const PocketMemberCandidate(userId: 2, name: 'Bob', userCode: 'US-02', role: 'Member', isOwner: false),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MentionAutocompleteInput(
              controller: controller,
              eligibleMembers: members,
              onSend: (text, mentions) {},
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap @ button
      final atButton = find.byIcon(Icons.alternate_email);
      expect(atButton, findsOneWidget);
      await tester.tap(atButton);
      await tester.pumpAndSettle();

      // Suggestions should appear
      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('Bob'), findsOneWidget);

      // Tap Alice to select mention
      await tester.tap(find.text('Alice'));
      await tester.pumpAndSettle();

      expect(controller.text, contains('@Alice '));
    });
  });

  group('ConversationCommentCard Widget Tests', () {
    testWidgets('Renders author, distinct mention format, and 1-level reply', (tester) async {
      final comment = ConversationComment(
        id: 1,
        targetType: 'TRANSACTION',
        targetId: 10,
        authorUserId: 1,
        authorName: 'Alice',
        authorUserCode: 'US-01',
        content: 'Hey @Bob can you check this expense?',
        createdAt: DateTime.now().subtract(const Duration(minutes: 5)),
        reactions: const [
          ReactionSummary(reactionType: '👍', count: 2, userReacted: true),
        ],
        mentions: const [
          CommentMention(userId: 2, username: '@Bob'),
        ],
        replies: [
          ConversationComment(
            id: 2,
            targetType: 'TRANSACTION',
            targetId: 10,
            parentId: 1,
            authorUserId: 2,
            authorName: 'Bob',
            authorUserCode: 'US-02',
            content: 'Checked and approved!',
            createdAt: DateTime.now().subtract(const Duration(minutes: 2)),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ConversationCommentCard(
              comment: comment,
              onReply: (_) {},
              onToggleReaction: (_, __) {},
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('@Bob'), findsOneWidget);
      expect(find.text('Bob'), findsOneWidget);
      expect(find.text('Checked and approved!'), findsOneWidget);
      expect(find.text('Reply'), findsOneWidget);
      expect(find.text('👍'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
    });
  });

  group('PocketDiscussionView Widget Tests', () {
    testWidgets('Renders empty state cleanly when autoFetch is false', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PocketDiscussionView(
              pocketId: 10,
              autoFetch: false,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(PocketDiscussionView), findsOneWidget);
      expect(find.text('No discussions yet'), findsOneWidget);
      expect(find.text('Start a conversation about shared budgets, supplies, or group plans.'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });
  });
}

void assertTrue(bool condition) => expect(condition, isTrue);
void assertEquals(dynamic actual, dynamic expected) => expect(actual, equals(expected));
