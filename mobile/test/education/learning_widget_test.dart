import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/presentation/screens/education_path_screen.dart';
import 'package:peggy/presentation/screens/education/learning_dlc_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('EducationPathScreen shows DLC download screen by default', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: EducationPathScreen(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(LearningDlcScreen), findsOneWidget);
    expect(find.text('DLC Expansion Manager'), findsOneWidget);
    expect(find.text('Economy Learning System'), findsOneWidget);
    expect(find.textContaining('Download Curriculum'), findsOneWidget);
  });
}
