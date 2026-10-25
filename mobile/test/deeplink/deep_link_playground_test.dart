import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/presentation/screens/deep_link_playground_screen.dart';

void main() {
  testWidgets('DeepLinkPlaygroundScreen renders tabs and widgets correctly', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: DeepLinkPlaygroundScreen(),
      ),
    );

    // Verify title and hero banner
    expect(find.text('Deep Linking Lab'), findsOneWidget);
    expect(find.text('Universal Intent Router'), findsOneWidget);
    expect(find.text('ACTIVE'), findsOneWidget);

    // Verify Tab headers
    expect(find.text('Presets'), findsOneWidget);
    expect(find.text('URI Tester'), findsOneWidget);
    expect(find.text('Audit Log'), findsOneWidget);

    // Verify at least one preset card is visible
    expect(find.text('QRIS Bank Handoff'), findsWidgets);
    expect(find.text('Dispatch Intent'), findsWidgets);

    // Switch to URI Tester tab
    await tester.tap(find.text('URI Tester'));
    await tester.pumpAndSettle();

    expect(find.text('Raw URI or Universal Link String'), findsOneWidget);
    expect(find.text('Simulate Intent'), findsOneWidget);
    expect(find.text('Copy Canonical'), findsOneWidget);
    expect(find.text('Valid Deep Link Syntax'), findsOneWidget);

    // Switch to Audit Log tab
    await tester.tap(find.text('Audit Log'));
    await tester.pumpAndSettle();

    expect(find.text('No Deep Link Intents Recorded Yet'), findsOneWidget);
  });
}
