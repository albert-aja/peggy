import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/presentation/providers/activity_provider.dart';
import 'package:peggy/presentation/providers/financial_obligation_provider.dart';
import 'package:peggy/presentation/providers/holiday_provider.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/calendar_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(
      envString:
          'SUPABASE_URL=https://placeholder.supabase.co\nSUPABASE_ANON_KEY=placeholder\nAPI_BASE_URL=http://localhost:8080\n',
    );
    try {
      await Supabase.initialize(
        url: 'https://placeholder.supabase.co',
        // ignore: deprecated_member_use
        anonKey: 'placeholder',
      );
    } catch (_) {
      // Supabase may already be initialized by another test in this process.
    }
  });

  testWidgets('calendar filter banner stays pinned and resets all filters', (
    tester,
  ) async {
    final obligationProvider = FinancialObligationProvider();
    final activityProvider = ActivityProvider();
    obligationProvider.setFilter('bill');
    obligationProvider.setAmountFilter(100, 500, label: '100–500');
    activityProvider.setAmountFilter(100, 500, label: '100–500');

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ThemeProvider>.value(value: ThemeProvider()),
          ChangeNotifierProvider<ActivityProvider>.value(
            value: activityProvider,
          ),
          ChangeNotifierProvider<FinancialObligationProvider>.value(
            value: obligationProvider,
          ),
          ChangeNotifierProvider<HolidayProvider>.value(
            value: HolidayProvider(),
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('en'),
          home: CalendarScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('2 active filters'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('reset_all_active_filters_button')),
      findsOneWidget,
    );

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pump();
    expect(find.byKey(const ValueKey('active_filters_banner')), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('reset_all_active_filters_button')),
    );
    await tester.pump();

    expect(obligationProvider.activeFilter, 'all');
    expect(find.byKey(const ValueKey('active_filters_banner')), findsNothing);
  });
}
