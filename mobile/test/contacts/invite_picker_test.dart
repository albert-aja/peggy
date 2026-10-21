import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/contact_model.dart';
import 'package:peggy/data/models/invite_candidate.dart';
import 'package:peggy/presentation/widgets/invite_picker_bottom_sheet.dart';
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

  group('InviteCandidate Model Tests', () {
    test('InviteCandidate deserializes correctly from backend JSON', () {
      final json = {
        'userId': 1002,
        'displayName': 'Alice Smith',
        'userCode': 'US-1002',
        'email': 'alice@example.com',
        'avatarUrl': 'https://example.com/avatar.png',
        'isContact': true,
        'lastInteractedAt': '2026-10-15T12:00:00Z',
        'interactionCount': 5,
        'score': 18.5,
      };

      final candidate = InviteCandidate.fromJson(json);

      expect(candidate.userId, 1002);
      expect(candidate.displayName, 'Alice Smith');
      expect(candidate.userCode, 'US-1002');
      expect(candidate.email, 'alice@example.com');
      expect(candidate.isContact, isTrue);
      expect(candidate.interactionCount, 5);
      expect(candidate.score, 18.5);
      expect(candidate.selectedRole, 'member');
    });

    test('toInviteePayload formats correctly for shared pocket creation', () {
      final candidate = InviteCandidate(
        userId: 42,
        displayName: 'Bob',
        userCode: 'US-0042',
        selectedRole: 'editor',
      );

      final payload = candidate.toInviteePayload();
      expect(payload['user_id'], 42);
      expect(payload['role'], 'editor');
    });

    test('PocketInviteeInput toJson formats correctly', () {
      const input = PocketInviteeInput(userId: 99, role: 'admin');
      expect(input.toJson(), {'user_id': 99, 'role': 'admin'});
    });
  });

  group('ContactModel Tests', () {
    test('ContactModel deserializes correctly from backend JSON', () {
      final json = {
        'id': 101,
        'contactUserId': 500,
        'status': 'accepted',
        'requestedBy': 1,
        'isRequester': true,
        'displayName': 'Charlie Brown',
        'userCode': 'US-0500',
        'email': 'charlie@example.com',
        'createTime': '2026-10-14T08:30:00Z',
      };

      final contact = ContactModel.fromJson(json);

      expect(contact.id, 101);
      expect(contact.contactUserId, 500);
      expect(contact.status, 'accepted');
      expect(contact.isRequester, isTrue);
      expect(contact.displayName, 'Charlie Brown');
      expect(contact.userCode, 'US-0500');
    });
  });

  group('InvitePickerBottomSheet Widget Tests', () {
    testWidgets('Renders bottom sheet header, search bar, and filter chips', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => const InvitePickerBottomSheet(),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Invite Members'), findsOneWidget);
      expect(find.byType(TextField), findsWidgets);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Contacts'), findsOneWidget);
      expect(find.text('Recent'), findsOneWidget);
      expect(find.text('Continue Without Invitees'), findsOneWidget);
    });

    testWidgets('Displays initialSelected count on bottom action button', (tester) async {
      final initial = [
        InviteCandidate(
          userId: 201,
          displayName: 'Diana Prince',
          userCode: 'US-0201',
          isContact: true,
          selectedRole: 'editor',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => InvitePickerBottomSheet(initialSelected: initial),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Add 1 Invitee'), findsOneWidget);
      expect(find.text('1 member selected'), findsOneWidget);
    });
  });
}
