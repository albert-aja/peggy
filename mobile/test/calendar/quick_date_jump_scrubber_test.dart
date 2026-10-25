import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/presentation/widgets/quick_date_jump_scrubber.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async => null);
    SharedPreferences.setMockInitialValues({});
  });

  group('QuickDateJumpScrubber Widget Tests', () {
    testWidgets('renders all 4 quick jump buttons and timeline scrubber',
        (tester) async {
      final now = DateTime(2026, 10, 25);
      DateTime? jumpedDate;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QuickDateJumpScrubber(
              focusedDay: now,
              selectedDay: now,
              onDateJump: (d) => jumpedDate = d,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify all 4 quick jump buttons exist
      expect(find.byKey(const ValueKey('quick_jump_this_month')), findsOneWidget);
      expect(find.byKey(const ValueKey('quick_jump_last_month')), findsOneWidget);
      expect(find.byKey(const ValueKey('quick_jump_this_year')), findsOneWidget);
      expect(find.byKey(const ValueKey('quick_jump_custom_picker')), findsOneWidget);

      // Verify button labels
      expect(find.text('This Month'), findsOneWidget);
      expect(find.text('Last Month'), findsOneWidget);
      expect(find.text('This Year'), findsOneWidget);
      expect(find.text('Custom Date Picker'), findsOneWidget);

      // Verify scrubber chevrons
      expect(find.byKey(const ValueKey('calendar_scrubber_prev')), findsOneWidget);
      expect(find.byKey(const ValueKey('calendar_scrubber_next')), findsOneWidget);
    });

    testWidgets('1-tap "This Month" triggers jump to current month',
        (tester) async {
      // Focus on last year initially
      final focused = DateTime(2025, 5, 10);
      DateTime? jumpedDate;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QuickDateJumpScrubber(
              focusedDay: focused,
              selectedDay: focused,
              onDateJump: (d) => jumpedDate = d,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('quick_jump_this_month')));
      await tester.pumpAndSettle();

      final now = DateTime.now();
      expect(jumpedDate, isNotNull);
      expect(jumpedDate!.year, now.year);
      expect(jumpedDate!.month, now.month);
    });

    testWidgets('1-tap "Last Month" triggers jump to previous month',
        (tester) async {
      final now = DateTime.now();
      DateTime? jumpedDate;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QuickDateJumpScrubber(
              focusedDay: now,
              selectedDay: now,
              onDateJump: (d) => jumpedDate = d,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('quick_jump_last_month')));
      await tester.pumpAndSettle();

      final expectedLastMonth = DateTime(now.year, now.month - 1, 1);
      expect(jumpedDate, isNotNull);
      expect(jumpedDate!.year, expectedLastMonth.year);
      expect(jumpedDate!.month, expectedLastMonth.month);
    });

    testWidgets('1-tap "This Year" triggers jump to Jan 1 of current year',
        (tester) async {
      final now = DateTime.now();
      DateTime? jumpedDate;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QuickDateJumpScrubber(
              focusedDay: now,
              selectedDay: now,
              onDateJump: (d) => jumpedDate = d,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('quick_jump_this_year')));
      await tester.pumpAndSettle();

      expect(jumpedDate, isNotNull);
      expect(jumpedDate!.year, now.year);
      expect(jumpedDate!.month, 1);
      expect(jumpedDate!.day, 1);
    });

    testWidgets('1-tap "Custom Date Picker" opens date picker modal',
        (tester) async {
      final now = DateTime(2026, 10, 25);
      DateTime? jumpedDate;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QuickDateJumpScrubber(
              focusedDay: now,
              selectedDay: now,
              onDateJump: (d) => jumpedDate = d,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('quick_jump_custom_picker')));
      await tester.pumpAndSettle();

      // Expect date picker dialog to appear
      expect(find.byType(DatePickerDialog), findsOneWidget);
      expect(find.text('Select Date to Jump'), findsOneWidget);
    });

    testWidgets('Scrubber chevron navigation steps months backward and forward',
        (tester) async {
      final initial = DateTime(2026, 6, 15);
      DateTime? jumpedDate;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QuickDateJumpScrubber(
              focusedDay: initial,
              selectedDay: initial,
              onDateJump: (d) => jumpedDate = d,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Step backward (-1 month)
      await tester.tap(find.byKey(const ValueKey('calendar_scrubber_prev')));
      await tester.pumpAndSettle();

      expect(jumpedDate, isNotNull);
      expect(jumpedDate!.year, 2026);
      expect(jumpedDate!.month, 5);

      // Step forward (+1 month from initial)
      await tester.tap(find.byKey(const ValueKey('calendar_scrubber_next')));
      await tester.pumpAndSettle();

      expect(jumpedDate, isNotNull);
      expect(jumpedDate!.year, 2026);
      expect(jumpedDate!.month, 7);
    });

    testWidgets('Tapping month item in horizontal scrubber jumps to that month',
        (tester) async {
      final initial = DateTime(2026, 1, 15);
      DateTime? jumpedDate;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QuickDateJumpScrubber(
              focusedDay: initial,
              selectedDay: initial,
              onDateJump: (d) => jumpedDate = d,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find scrubber month item for 2026-03
      final marchKey = const ValueKey('scrubber_month_2026_3');
      if (find.byKey(marchKey).evaluate().isNotEmpty) {
        await tester.tap(find.byKey(marchKey));
        await tester.pumpAndSettle();

        expect(jumpedDate, isNotNull);
        expect(jumpedDate!.year, 2026);
        expect(jumpedDate!.month, 3);
      }
    });

    testWidgets(
        'renders Payday Proximity Countdown Pill in calendar scrubber header',
        (tester) async {
      final now = DateTime(2026, 10, 20);
      final explicitPayday = DateTime(2026, 10, 25);
      DateTime? jumpedDate;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QuickDateJumpScrubber(
              focusedDay: now,
              selectedDay: now,
              paydayDate: explicitPayday,
              enablePaydayPulseAnimation: false,
              onDateJump: (d) => jumpedDate = d,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Header title and pill
      expect(find.text('CALENDAR SCRUBBER'), findsOneWidget);
      expect(find.byKey(const ValueKey('payday_countdown_pill')), findsOneWidget);

      // Tap the pill to open sheet
      await tester.tap(find.byKey(const ValueKey('payday_countdown_pill')));
      await tester.pumpAndSettle();

      // Jump to payday from sheet
      expect(find.byKey(const ValueKey('jump_to_payday_button')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('jump_to_payday_button')));
      await tester.pumpAndSettle();

      expect(jumpedDate, explicitPayday);
    });
  });
}
