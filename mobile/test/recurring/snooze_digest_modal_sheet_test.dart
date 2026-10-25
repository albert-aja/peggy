import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/snooze_digest_item.dart';
import 'package:peggy/domain/services/snooze_digest_service.dart';
import 'package:peggy/presentation/widgets/snooze_digest_modal_sheet.dart';

class _MockSnoozeDigestService extends SnoozeDigestService {
  _MockSnoozeDigestService() : super.mock();

  bool executeCalled = false;
  bool reSnoozeCalled = false;
  bool skipCalled = false;

  @override
  Future<void> executeCommitmentNow(
    SnoozeDigestItem item, {
    bool bypassAuth = false,
  }) async {
    executeCalled = true;
  }

  @override
  Future<DateTime> resnoozeCommitmentPlus3Days(SnoozeDigestItem item) async {
    reSnoozeCalled = true;
    return item.snoozedUntil.add(const Duration(days: 3));
  }

  @override
  Future<void> skipCommitmentCycle(SnoozeDigestItem item) async {
    skipCalled = true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget createTestApp(Widget child) {
    return MaterialApp(
      home: Scaffold(
        body: child,
      ),
    );
  }

  group('SnoozeDigestModalSheet Widget Tests', () {
    late _MockSnoozeDigestService mockService;

    setUp(() {
      mockService = _MockSnoozeDigestService();
    });

    testWidgets('renders empty state when there are no snoozed commitments waking up', (tester) async {
      final emptySummary = SnoozeDigestSummary(
        generatedAt: DateTime(2026, 10, 25),
        items: [],
      );

      await tester.pumpWidget(createTestApp(
        SnoozeDigestModalSheet(
          service: mockService,
          initialSummary: emptySummary,
        ),
      ));
      await tester.pump();

      expect(find.text('Smart Snooze Digest'), findsOneWidget);
      expect(find.text('All Caught Up!'), findsOneWidget);
      expect(find.text('No snoozed commitments waking up today'), findsOneWidget);
      expect(find.text('Close Digest'), findsOneWidget);
    });

    testWidgets('renders commitment card and 1-tap buttons', (tester) async {
      final now = DateTime(2026, 10, 25);
      final summary = SnoozeDigestSummary(
        generatedAt: now,
        items: [
          SnoozeDigestItem(
            id: 'rule_1',
            sourceId: 'rule-1',
            type: SnoozeCommitmentType.recurringRule,
            title: 'Netflix Premium Subscription',
            amount: 186000,
            snoozedUntil: now,
            originalDueDate: now.subtract(const Duration(days: 5)),
            cadenceLabel: 'Monthly',
          ),
        ],
      );

      await tester.pumpWidget(createTestApp(
        SnoozeDigestModalSheet(
          service: mockService,
          initialSummary: summary,
        ),
      ));
      await tester.pump();

      expect(find.text('Smart Snooze Digest'), findsOneWidget);
      expect(find.text('Netflix Premium Subscription'), findsOneWidget);
      expect(find.text('Execute Now'), findsOneWidget);
      expect(find.text('Re-Snooze +3d'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
    });

    testWidgets('tapping "Execute Now" triggers executeCommitmentNow and updates card', (tester) async {
      final now = DateTime(2026, 10, 25);
      final summary = SnoozeDigestSummary(
        generatedAt: now,
        items: [
          SnoozeDigestItem(
            id: 'rule_1',
            sourceId: 'rule-1',
            type: SnoozeCommitmentType.recurringRule,
            title: 'Electricity Token PLN',
            amount: 300000,
            snoozedUntil: now,
            originalDueDate: now.subtract(const Duration(days: 3)),
            cadenceLabel: 'Monthly',
          ),
        ],
      );

      await tester.pumpWidget(createTestApp(
        SnoozeDigestModalSheet(
          service: mockService,
          initialSummary: summary,
        ),
      ));
      await tester.pump();

      expect(find.text('Execute Now'), findsOneWidget);
      await tester.tap(find.text('Execute Now'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(mockService.executeCalled, isTrue);
      expect(find.text('Executed to Ledger (Cadence Advanced)'), findsOneWidget);
      expect(find.text('Done (All Resolved)'), findsOneWidget);
    });

    testWidgets('tapping "Re-Snooze +3d" triggers resnoozeCommitmentPlus3Days and updates card', (tester) async {
      final now = DateTime(2026, 10, 25);
      final summary = SnoozeDigestSummary(
        generatedAt: now,
        items: [
          SnoozeDigestItem(
            id: 'rule_1',
            sourceId: 'rule-1',
            type: SnoozeCommitmentType.recurringRule,
            title: 'Indihome Fiber WiFi',
            amount: 450000,
            snoozedUntil: now,
            originalDueDate: now.subtract(const Duration(days: 2)),
            cadenceLabel: 'Monthly',
          ),
        ],
      );

      await tester.pumpWidget(createTestApp(
        SnoozeDigestModalSheet(
          service: mockService,
          initialSummary: summary,
        ),
      ));
      await tester.pump();

      expect(find.text('Re-Snooze +3d'), findsOneWidget);
      await tester.tap(find.text('Re-Snooze +3d'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(mockService.reSnoozeCalled, isTrue);
      expect(find.text('Re-Snoozed +3 Days'), findsOneWidget);
      expect(find.text('Done (All Resolved)'), findsOneWidget);
    });

    testWidgets('tapping "Skip" triggers skipCommitmentCycle and updates card', (tester) async {
      final now = DateTime(2026, 10, 25);
      final summary = SnoozeDigestSummary(
        generatedAt: now,
        items: [
          SnoozeDigestItem(
            id: 'rule_1',
            sourceId: 'rule-1',
            type: SnoozeCommitmentType.recurringRule,
            title: 'Gym Club Pass',
            amount: 350000,
            snoozedUntil: now,
            originalDueDate: now.subtract(const Duration(days: 2)),
            cadenceLabel: 'Monthly',
          ),
        ],
      );

      await tester.pumpWidget(createTestApp(
        SnoozeDigestModalSheet(
          service: mockService,
          initialSummary: summary,
        ),
      ));
      await tester.pump();

      expect(find.text('Skip'), findsOneWidget);
      await tester.tap(find.text('Skip'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(mockService.skipCalled, isTrue);
      expect(find.text('Cycle Skipped (Zero Balance Impact)'), findsOneWidget);
      expect(find.text('Done (All Resolved)'), findsOneWidget);
    });
  });
}
