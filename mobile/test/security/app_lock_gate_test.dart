import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/domain/services/app_lock_service.dart';
import 'package:peggy/presentation/widgets/app_lock_gate.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppLockGate Widget Tests', () {
    late AppLockService lockService;

    setUp(() async {
      SharedPreferences.setMockInitialValues({
        AppLockService.keyAppLockEnabled: true,
        AppLockService.keyTimeoutSeconds: 60,
        AppLockService.keyPrivacyBlurEnabled: true,
        AppLockService.keyBiometricEnabled: false,
      });

      lockService = AppLockService();
      await lockService.initialize();
      lockService.unlock();
    });

    Widget buildTestWidget() {
      return const MaterialApp(
        home: AppLockGate(
          child: Scaffold(
            body: Center(
              child: Text('Protected Bank Dashboard Content'),
            ),
          ),
        ),
      );
    }

    testWidgets('Renders child application content when unlocked', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Protected Bank Dashboard Content'), findsOneWidget);
      expect(find.text('Peggy Financial Guard'), findsNothing);
      expect(find.text('Welcome Back'), findsNothing);
    });

    testWidgets('Renders multitasking privacy shield when backgrounded', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Trigger privacy shield active
      lockService.onAppBackgrounded(hasActiveSession: true);
      await tester.pumpAndSettle();

      expect(find.text('Peggy Financial Guard'), findsOneWidget);
      expect(find.text('Financial data protected in app switcher'), findsOneWidget);
    });

    testWidgets('Renders full-screen passcode lock screen when isLocked is true', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      lockService.lockNow();
      await tester.pumpAndSettle();

      expect(find.text('Welcome Back'), findsOneWidget);
      expect(find.text('Enter your 6-digit passcode to unlock Peggy'), findsOneWidget);

      // Verify numeric keypad 0-9 digits are present
      for (int i = 0; i <= 9; i++) {
        expect(find.text('$i'), findsOneWidget);
      }

      // Enter digits
      await tester.tap(find.text('1'));
      await tester.tap(find.text('2'));
      await tester.tap(find.text('3'));
      await tester.pump();

      // Tap backspace
      await tester.tap(find.byIcon(Icons.backspace_outlined));
      await tester.pump();

      // Explicit unlock removes lock overlay
      lockService.unlock();
      await tester.pumpAndSettle();

      expect(find.text('Welcome Back'), findsNothing);
      expect(find.text('Protected Bank Dashboard Content'), findsOneWidget);
    });
  });
}
