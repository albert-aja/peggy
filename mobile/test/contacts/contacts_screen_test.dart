import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/presentation/screens/contacts_screen.dart';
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

  testWidgets('ContactsScreen renders AppBar and 3 Tab titles', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ContactsScreen(),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Verify AppBar title
    expect(find.text('Contacts & Friends'), findsOneWidget);

    // Verify Tab headers
    expect(find.textContaining('Contacts'), findsWidgets);
    expect(find.textContaining('Requests'), findsOneWidget);
    expect(find.textContaining('Blocked'), findsOneWidget);

    // Verify Add Contact action icon
    expect(find.byIcon(Icons.person_add_alt_1), findsOneWidget);
  });

  testWidgets('Tapping Add Contact icon opens the dialog', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ContactsScreen(),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Tap Add Contact button in AppBar
    await tester.tap(find.byIcon(Icons.person_add_alt_1));
    await tester.pumpAndSettle();

    // Verify dialog contents
    expect(find.text('Add Contact'), findsOneWidget);
    expect(find.text('User Code or Email'), findsOneWidget);
    expect(find.text('Send Request'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);

    // Dismiss dialog
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Send Request'), findsNothing);
  });
}
