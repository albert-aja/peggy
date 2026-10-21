import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/presentation/screens/auth_screen.dart';
import 'package:peggy/presentation/screens/forgot_password_screen.dart';
import 'package:peggy/presentation/screens/pin_entry_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Widget _wrapWithLocalization(Widget child) {
  return MaterialApp(
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('en'), Locale('id')],
    locale: const Locale('en'),
    home: child,
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(
      envString:
          'SUPABASE_URL=https://placeholder.supabase.co\nSUPABASE_ANON_KEY=placeholder-anon-key\n',
    );
    try {
      await Supabase.initialize(
        url: 'https://placeholder.supabase.co',
        anonKey: 'placeholder-anon-key',
      );
    } catch (_) {
      // Already initialized in other test suite
    }
  });

  group('PINEntryScreen Tests', () {
    testWidgets('PINEntryScreen enters digits and triggers submit at 6 digits',
        (tester) async {
      String submittedPIN = '';

      await tester.pumpWidget(
        _wrapWithLocalization(
          PINEntryScreen(
            onPINSubmitted: (pin) {
              submittedPIN = pin;
            },
            title: 'Enter PIN',
            showForgotPIN: true,
            showBiometricBtn: true,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Enter PIN'), findsOneWidget);
      expect(find.text('Forgot PIN?'), findsOneWidget);
      expect(find.byIcon(Icons.fingerprint), findsOneWidget);

      // Tap 1, 2, 3, 4, 5, 6
      for (final digit in ['1', '2', '3', '4', '5', '6']) {
        await tester.tap(find.text(digit));
        await tester.pump();
      }

      await tester.pump(const Duration(milliseconds: 350));
      expect(submittedPIN, equals('123456'));
    });

    testWidgets('PINEntryScreen triggers onForgotPIN callback when tapped',
        (tester) async {
      bool forgotPINTapped = false;

      await tester.pumpWidget(
        _wrapWithLocalization(
          PINEntryScreen(
            onPINSubmitted: (_) {},
            onForgotPIN: () {
              forgotPINTapped = true;
            },
            showForgotPIN: true,
          ),
        ),
      );
      await tester.pump();

      await tester.ensureVisible(find.text('Forgot PIN?'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Forgot PIN?'));
      await tester.pump();

      expect(forgotPINTapped, isTrue);
    });

    testWidgets('PINEntryScreen triggers onBiometricTap callback when fingerprint tapped',
        (tester) async {
      bool biometricTapped = false;

      await tester.pumpWidget(
        _wrapWithLocalization(
          PINEntryScreen(
            onPINSubmitted: (_) {},
            onBiometricTap: () {
              biometricTapped = true;
            },
            showBiometricBtn: true,
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.byIcon(Icons.fingerprint));
      await tester.pump();

      expect(biometricTapped, isTrue);
    });
  });

  group('ForgotPasswordScreen Tests', () {
    testWidgets('Renders request code view initially with email and action buttons',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithLocalization(
          const ForgotPasswordScreen(initialEmail: 'test@example.com'),
        ),
      );
      await tester.pump();

      expect(find.text('Reset Password'), findsOneWidget);
      expect(find.text('Send Recovery Code'), findsOneWidget);
      expect(find.text('test@example.com'), findsOneWidget);
      expect(find.text('Already have a recovery code?'), findsOneWidget);
    });

    testWidgets('Tapping Already have code switches to code and new password inputs',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithLocalization(
          const ForgotPasswordScreen(initialEmail: 'test@example.com'),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Already have a recovery code?'));
      await tester.pump();

      expect(find.text('New Password'), findsWidgets);
      expect(find.text('Confirm New Password'), findsOneWidget);
      expect(find.text('Recovery Code'), findsOneWidget);
      expect(find.text('Verify & Update Password'), findsOneWidget);
    });

    testWidgets('Validates password mismatch on submit', (tester) async {
      await tester.pumpWidget(
        _wrapWithLocalization(
          const ForgotPasswordScreen(
            initialEmail: 'test@example.com',
            isRecoverySession: true,
          ),
        ),
      );
      await tester.pump();

      // Enter different passwords
      final passwordFields = find.byType(TextField);
      expect(passwordFields, findsNWidgets(2));

      await tester.enterText(passwordFields.at(0), 'password123');
      await tester.enterText(passwordFields.at(1), 'mismatch456');
      await tester.pump();

      await tester.tap(find.text('Verify & Update Password'));
      await tester.pump();

      expect(find.text('Passwords do not match'), findsOneWidget);
    });

    testWidgets('Validates password length less than 6 chars', (tester) async {
      await tester.pumpWidget(
        _wrapWithLocalization(
          const ForgotPasswordScreen(
            initialEmail: 'test@example.com',
            isRecoverySession: true,
          ),
        ),
      );
      await tester.pump();

      final passwordFields = find.byType(TextField);
      await tester.enterText(passwordFields.at(0), '123');
      await tester.enterText(passwordFields.at(1), '123');
      await tester.pump();

      await tester.tap(find.text('Verify & Update Password'));
      await tester.pump();

      expect(find.text('Password must be at least 6 characters'), findsOneWidget);
    });
  });

  group('AuthScreen Integration Tests', () {
    testWidgets('AuthScreen renders Google OAuth button and Forgot Password button',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithLocalization(const AuthScreen()),
      );
      await tester.pump();

      expect(find.text('Sign In'), findsWidgets);
      expect(find.text('Forgot Password?'), findsOneWidget);
      expect(find.text('Sign in with Google'), findsOneWidget);
      expect(find.text('OR'), findsOneWidget);
    });
  });
}
