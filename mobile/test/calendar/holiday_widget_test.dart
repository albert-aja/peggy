import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_holiday_repository.dart';
import 'package:peggy/data/models/holiday_intelligence_models.dart';
import 'package:peggy/data/models/public_holiday.dart';
import 'package:peggy/domain/services/holiday_service.dart';
import 'package:peggy/presentation/providers/holiday_provider.dart';
import 'package:peggy/presentation/widgets/holiday_banner_card.dart';
import 'package:peggy/presentation/widgets/holiday_intelligence_sheet.dart';
import 'package:peggy/presentation/widgets/holiday_surge_warning_card.dart';
import 'package:peggy/presentation/widgets/payday_alignment_card.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('HolidayBannerCard Widget Tests', () {
    testWidgets('renders Tanggal Merah badge, Indonesian name, and Long Weekend tag', (tester) async {
      final holiday = PublicHoliday(
        date: '2026-08-17',
        localName: 'Hari Ulang Tahun Kemerdekaan RI Ke-81',
        name: 'Independence Day',
      );

      bool tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HolidayBannerCard(
              holiday: holiday,
              onTap: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Tanggal Merah'), findsOneWidget);
      expect(find.text('Hari Ulang Tahun Kemerdekaan RI Ke-81'), findsOneWidget);
      expect(find.text('Independence Day'), findsOneWidget);
      expect(find.text('🌴 Long Weekend'), findsOneWidget);

      await tester.tap(find.byType(HolidayBannerCard));
      await tester.pump();
      expect(tapped, true);
    });

    testWidgets('renders Cuti Bersama badge when marked', (tester) async {
      final cuti = PublicHoliday(
        date: '2026-03-23',
        localName: 'Cuti Bersama Hari Raya Idul Fitri',
        name: 'Eid al-Fitr Joint Holiday',
        isCutiBersama: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HolidayBannerCard(holiday: cuti),
          ),
        ),
      );

      expect(find.text('Cuti Bersama'), findsOneWidget);
      expect(find.text('Cuti Bersama Hari Raya Idul Fitri'), findsOneWidget);
    });
  });

  group('HolidaySurgeWarningCard Widget Tests', () {
    testWidgets('renders warning title, days countdown, risk categories, and buffer', (tester) async {
      final holiday = PublicHoliday(
        date: '2026-03-21',
        localName: 'Hari Raya Idul Fitri',
        name: 'Eid al-Fitr',
      );

      final warning = HolidaySurgeWarning(
        holiday: holiday,
        daysUntilHoliday: 5,
        severity: SurgeSeverity.extreme,
        projectedSurgePercentage: 65,
        highRiskCategories: const ['Gifts & Family', 'Dining Out'],
        recommendedSpendingCap: 2000000,
        suggestedReserveBuffer: 1500000,
        advisoryMessage: 'Festive season surge ahead in 5 days.',
      );

      bool bufferPlanned = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HolidaySurgeWarningCard(
              warning: warning,
              onPlanBuffer: () => bufferPlanned = true,
            ),
          ),
        ),
      );

      expect(find.text('Pre-Holiday Budget Surge Warning'), findsOneWidget);
      expect(find.text('in 5d'), findsOneWidget);
      expect(find.text('Festive season surge ahead in 5 days.'), findsOneWidget);
      expect(find.text('🔥 Gifts & Family'), findsOneWidget);
      expect(find.text('🔥 Dining Out'), findsOneWidget);
      expect(find.text('Set Buffer'), findsOneWidget);

      await tester.tap(find.text('Set Buffer'));
      await tester.pump();
      expect(bufferPlanned, true);
    });
  });

  group('PaydayAlignmentCard Widget Tests', () {
    testWidgets('renders Golden Weekend celebration alignment', (tester) async {
      final holiday = PublicHoliday(
        date: '2026-08-17',
        localName: 'HUT RI Ke-81',
        name: 'Independence Day',
      );

      final alignment = PaydayHolidayAlignment(
        type: PaydayHolidayAlignmentType.goldenWeekend,
        title: '🌴 Golden Long Weekend Ahead',
        description: 'Payday on Friday connects directly with long weekend.',
        paydayDate: DateTime(2026, 8, 14),
        holiday: holiday,
        daysDifference: 3,
        recommendation: 'Cap discretionary spending during the first 72 hours.',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PaydayAlignmentCard(alignment: alignment),
          ),
        ),
      );

      expect(find.text('🌴 Golden Long Weekend Ahead'), findsOneWidget);
      expect(find.text('Payday on Friday connects directly with long weekend.'), findsOneWidget);
      expect(find.text('Cap discretionary spending during the first 72 hours.'), findsOneWidget);
    });
  });

  group('HolidayIntelligenceSheet Widget Tests', () {
    late AppDatabase appDb;
    late LocalHolidayRepository repository;
    late HolidayService service;
    late HolidayProvider provider;

    setUp(() async {
      appDb = AppDatabase();
      await appDb.initInMemory();
      repository = LocalHolidayRepository(appDb: appDb);
      service = HolidayService(repository: repository);
      provider = HolidayProvider(service: service);
      await provider.initialize(initialMonth: DateTime(2026, 8, 1));
    });

    tearDown(() async {
      await appDb.close();
    });

    testWidgets('renders tabs, country chips, and focused holiday hero', (tester) async {
      final holiday = PublicHoliday(
        date: '2026-08-17',
        localName: 'Hari Ulang Tahun Kemerdekaan RI Ke-81',
        name: 'Independence Day',
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<HolidayProvider>.value(
          value: provider,
          child: MaterialApp(
            home: Scaffold(
              body: HolidayIntelligenceSheet(initialHoliday: holiday),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Holiday & Calendar Intelligence'), findsOneWidget);
      expect(find.text('🇮🇩 ID'), findsOneWidget);
      expect(find.text('🇺🇸 US'), findsOneWidget);
      expect(find.text('Hari Ulang Tahun Kemerdekaan RI Ke-81'), findsWidgets);
      expect(find.text('Plan Spending'), findsOneWidget);

      // Verify Tab headers
      expect(find.textContaining('Holidays'), findsOneWidget);
      expect(find.textContaining('Payday'), findsOneWidget);
      expect(find.textContaining('Surges'), findsOneWidget);
    });
  });
}
