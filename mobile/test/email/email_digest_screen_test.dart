import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/presentation/screens/email_digest_screen.dart';

void main() {
  testWidgets('EmailDigestScreen renders preferences, KPI preview, and action button', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: EmailDigestScreen(),
      ),
    );

    // Initial pump & settle async data loading
    await tester.pumpAndSettle();

    // Verify Hero header
    expect(find.text('Monthly Intelligence Digest'), findsOneWidget);
    expect(find.text('Delivered on 1st of every month'), findsOneWidget);

    // Verify Preferences switches
    expect(find.text('Monthly Financial Digest'), findsOneWidget);
    expect(find.text('Budget Limit Alerts'), findsOneWidget);
    expect(find.text('Bill & Recurrence Reminders'), findsOneWidget);
    expect(find.text('Delivery Email'), findsOneWidget);

    // Verify KPI preview metrics
    expect(find.text('TOTAL INFLOW'), findsOneWidget);
    expect(find.text('TOTAL OUTFLOW'), findsOneWidget);
    expect(find.text('NET SAVINGS'), findsOneWidget);
    expect(find.text('SAVINGS RATE'), findsOneWidget);

    // Verify Action button
    expect(find.text('Send Digest to My Email Now'), findsOneWidget);

    // Scroll to action button and tap
    await tester.ensureVisible(find.text('Send Digest to My Email Now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send Digest to My Email Now'));
    await tester.pumpAndSettle();

    // Verify success snackbar appears
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.textContaining('Digest email sent to'), findsOneWidget);
  });
}
