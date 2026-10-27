import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:peggy/data/models/calendar_activity.dart';
import 'package:peggy/data/models/financial_obligation.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/widgets/activity_card.dart';
import 'package:peggy/presentation/widgets/obligation_card.dart';
import 'package:peggy/presentation/widgets/quick_date_jump_scrubber.dart';
import 'package:peggy/presentation/widgets/transaction_card.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
          (MethodCall _) async => null,
        );
  });

  testWidgets('theme gives common controls 48 dp targets', (tester) async {
    final theme = ThemeProvider().getLightTheme();
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Wrap(
            children: [
              IconButton(
                key: const ValueKey('accessibility_icon_button'),
                tooltip: 'Open',
                onPressed: () {},
                icon: const Icon(Icons.open_in_new),
              ),
              TextButton(
                key: const ValueKey('accessibility_text_button'),
                onPressed: () {},
                child: const Text('Open'),
              ),
              ChoiceChip(
                key: const ValueKey('accessibility_filter_chip'),
                label: const Text('Food'),
                selected: false,
                onSelected: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final key in const [
      ValueKey('accessibility_icon_button'),
      ValueKey('accessibility_text_button'),
      ValueKey('accessibility_filter_chip'),
    ]) {
      final size = tester.getSize(find.byKey(key));
      expect(size.width, greaterThanOrEqualTo(48), reason: '$key width');
      expect(size.height, greaterThanOrEqualTo(48), reason: '$key height');
    }
    expect(find.byTooltip('Open'), findsOneWidget);
  });

  testWidgets('month capsule has accessible name, selected state, and target', (
    tester,
  ) async {
    final selected = DateTime.now();
    final monthKey = ValueKey(
      'scrubber_month_${selected.year}_${selected.month}',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QuickDateJumpScrubber(
            focusedDay: selected,
            selectedDay: selected,
            onDateJump: (_) {},
            showPaydayCountdownPill: false,
            enablePaydayPulseAnimation: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final capsule = find.byKey(monthKey);
    expect(tester.getSize(capsule).width, greaterThanOrEqualTo(48));
    expect(tester.getSize(capsule).height, greaterThanOrEqualTo(48));
    final semantics = tester.getSemantics(capsule).getSemanticsData();
    expect(semantics.label, DateFormat('MMMM yyyy').format(selected));
    expect(semantics.flagsCollection.isButton, isTrue);
    expect(semantics.flagsCollection.isSelected, Tristate.isTrue);
  });

  testWidgets('long transaction and activity text do not overflow cards', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final longName =
        'Warung Makan Tradisional Nusantara dengan Nama Cabang yang Sangat Panjang di Jakarta Selatan';
    final now = DateTime(2025, 4, 12);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.8)),
          child: child!,
        ),
        home: Scaffold(
          body: ListView(
            children: [
              TransactionCard(
                transaction: Transaction(
                  id: 'long-transaction',
                  title: longName,
                  description:
                      'Catatan pembelian makanan keluarga dengan rincian pesanan yang panjang dan #makan_malam',
                  amount: 125000,
                  type: TransactionType.expense,
                  category: 'food',
                  date: now,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'transaction card');

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.8)),
          child: child!,
        ),
        home: Scaffold(
          body: ListView(
            children: [
              ObligationCard(
                obligation: FinancialObligation(
                  id: 'long-obligation',
                  userId: 'test-user',
                  title: longName,
                  type: ObligationType.custom,
                  direction: ObligationDirection.outflow,
                  amount: 125000,
                  dueDate: '2025-04-12',
                  notes:
                      'Catatan pembayaran rutin dengan keterangan panjang untuk memastikan teks tidak terpotong.',
                  createdAt: now,
                  updatedAt: now,
                ),
              ),
              ActivityCard(
                activity: CalendarActivity(
                  id: 'long-activity',
                  userId: 'test-user',
                  title: longName,
                  activityDate: '2025-04-12',
                  activityTime: '18:30',
                  budget: 125000,
                  note:
                      'Catatan kegiatan keluarga dengan deskripsi panjang yang harus tetap terbaca tanpa meluber dari kartu agenda.',
                  createdAt: now,
                  updatedAt: now,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.textContaining(longName), findsWidgets);
  });
}
