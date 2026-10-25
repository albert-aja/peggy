import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/domain/services/payday_proximity_service.dart';
import 'package:peggy/presentation/widgets/payday_countdown_pill.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel =
        MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            channel, (MethodCall methodCall) async => null);
    SharedPreferences.setMockInitialValues({});
  });

  group('PaydayCountdownPill Widget Tests', () {
    testWidgets('renders celebration pill when payday is today',
        (tester) async {
      final info = PaydayProximityInfo(
        paydayDate: DateTime(2026, 10, 25),
        originalScheduledDate: DateTime(2026, 10, 25),
        daysRemaining: 0,
        anticipatedSalaryAmount: 10000000.0,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: PaydayCountdownPill(proximity: info),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byKey(const ValueKey('payday_countdown_pill')), findsOneWidget);
      expect(find.text('🎉 Payday Today!'), findsOneWidget);
      expect(find.byIcon(Icons.celebration_rounded), findsOneWidget);
    });

    testWidgets('renders cash-crunch pill when 2 days remaining',
        (tester) async {
      final info = PaydayProximityInfo(
        paydayDate: DateTime(2026, 10, 25),
        originalScheduledDate: DateTime(2026, 10, 25),
        daysRemaining: 2,
        safeToSpendBuffer: 500000.0,
        dailySafeRunRate: 250000.0,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: PaydayCountdownPill(proximity: info),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byKey(const ValueKey('payday_countdown_pill')), findsOneWidget);
      expect(find.text('💰 Payday in 2 days'), findsOneWidget);
      expect(find.byIcon(Icons.hourglass_top_rounded), findsOneWidget);
    });

    testWidgets('renders early payday lightning badge when weekend shifted',
        (tester) async {
      final info = PaydayProximityInfo(
        paydayDate: DateTime(2026, 10, 23),
        originalScheduledDate: DateTime(2026, 10, 25),
        daysRemaining: 5,
        isEarlyPayday: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: PaydayCountdownPill(proximity: info),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('⚡ Early Payday in 5 days'), findsOneWidget);
      expect(find.byIcon(Icons.bolt_rounded), findsOneWidget);
    });

    testWidgets('tapping pill opens PaydayBudgetingSheet and jumps to payday date',
        (tester) async {
      final paydayDate = DateTime(2026, 10, 25);
      final info = PaydayProximityInfo(
        paydayDate: paydayDate,
        originalScheduledDate: paydayDate,
        daysRemaining: 3,
        safeToSpendBuffer: 750000.0,
        dailySafeRunRate: 250000.0,
        anticipatedSalaryAmount: 12000000.0,
      );

      DateTime? jumpedDate;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: PaydayCountdownPill(
                proximity: info,
                enablePulseAnimation: false,
                onDateJump: (d) => jumpedDate = d,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // Tap the pill to open bottom sheet
      await tester.tap(find.byKey(const ValueKey('payday_countdown_pill')));
      await tester.pumpAndSettle();

      // Verify sheet is open
      expect(find.text('Pre-Payday Cash Budgeting'), findsOneWidget);
      expect(find.text('Safe Daily Spend Run Rate'), findsOneWidget);
      expect(find.text('Salary Inflow Nominal'), findsOneWidget);
      expect(find.text('Jump to Payday Date'), findsOneWidget);

      // Tap "Jump to Payday Date"
      await tester.tap(find.byKey(const ValueKey('jump_to_payday_button')));
      await tester.pumpAndSettle();

      expect(jumpedDate, paydayDate);
    });
  });
}
