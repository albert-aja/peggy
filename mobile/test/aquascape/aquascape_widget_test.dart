import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/presentation/screens/aquascape_screen.dart';
import 'package:peggy/presentation/screens/aquascape/aquascape_dlc_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('AquascapeScreen shows DLC download screen by default', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AquascapeScreen(),
      ),
    );

    // Initial loading pump
    await tester.pumpAndSettle();

    // Verify DLC Expansion Manager is displayed
    expect(find.byType(AquascapeDlcScreen), findsOneWidget);
    expect(find.text('DLC Expansion Manager'), findsOneWidget);
    expect(find.text('Aquascape: Living Ocean'), findsOneWidget);
    expect(find.textContaining('Download & Install'), findsOneWidget);
  });
}
