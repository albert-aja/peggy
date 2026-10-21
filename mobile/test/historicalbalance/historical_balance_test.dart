import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:peggy/data/models/historical_balance.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/historical_balance_screen.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (MethodCall methodCall) async => null,
    );
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(
      envString:
          'SUPABASE_URL=https://placeholder.supabase.co\nSUPABASE_ANON_KEY=placeholder-anon-key\nAPI_BASE_URL=http://localhost:8080\n',
    );
    try {
      await Supabase.initialize(
        url: 'https://placeholder.supabase.co',
        // ignore: deprecated_member_use
        anonKey: 'placeholder-anon-key',
      );
    } catch (_) {}
  });

  group('HistoricalBalance Models Unit Tests', () {
    test('HistoricalBalancePoint correctly deserializes from JSON', () {
      final json = {
        'date': '2026-03-15T00:00:00.000Z',
        'balance': 1500000.50,
        'currency': 'IDR',
        'coverageStatus': 'COMPLETE',
        'transactionCount': 4,
        'netChange': 250000.0,
      };

      final point = HistoricalBalancePoint.fromJson(json);

      expect(point.date.year, 2026);
      expect(point.date.month, 3);
      expect(point.date.day, 15);
      expect(point.balance, 1500000.50);
      expect(point.currency, 'IDR');
      expect(point.coverageStatus, HistoricalCoverageStatus.complete);
      expect(point.transactionCount, 4);
      expect(point.netChange, 250000.0);
    });

    test('HistoricalBalanceSeries parses coverage status and points list', () {
      final json = {
        'pocketId': 'pocket-101',
        'pocketName': 'Main BCA',
        'currency': 'IDR',
        'from': '2026-01-01T00:00:00.000Z',
        'to': '2026-03-15T00:00:00.000Z',
        'interval': 'day',
        'startingBalance': 1000000.0,
        'endingBalance': 1150000.0,
        'netChange': 150000.0,
        'percentageChange': 15.0,
        'overallCoverage': 'COMPLETE',
        'reconstructionPending': false,
        'series': [
          {'date': '2026-01-01T00:00:00.000Z', 'balance': 1000000.0, 'currency': 'IDR', 'coverageStatus': 'COMPLETE', 'netChange': 0.0},
          {'date': '2026-01-02T00:00:00.000Z', 'balance': 1200000.0, 'currency': 'IDR', 'coverageStatus': 'COMPLETE', 'netChange': 200000.0},
          {'date': '2026-01-03T00:00:00.000Z', 'balance': 1150000.0, 'currency': 'IDR', 'coverageStatus': 'COMPLETE', 'netChange': -50000.0},
        ],
      };

      final series = HistoricalBalanceSeries.fromJson(json);

      expect(series.pocketId, 'pocket-101');
      expect(series.pocketName, 'Main BCA');
      expect(series.currency, 'IDR');
      expect(series.overallCoverage, HistoricalCoverageStatus.complete);
      expect(series.reconstructionPending, isFalse);
      expect(series.startingBalance, 1000000.0);
      expect(series.endingBalance, 1150000.0);
      expect(series.netChange, 150000.0);
      expect(series.series.length, 3);
      expect(series.series.first.balance, 1000000.0);
      expect(series.series.last.balance, 1150000.0);
    });

    test('HistoricalCoverageStatus handles all status enums correctly', () {
      expect(HistoricalCoverageStatus.fromString('COMPLETE'), HistoricalCoverageStatus.complete);
      expect(HistoricalCoverageStatus.fromString('RECONSTRUCTED_PARTIAL'), HistoricalCoverageStatus.reconstructedPartial);
      expect(HistoricalCoverageStatus.fromString('UNAVAILABLE'), HistoricalCoverageStatus.unavailable);
      expect(HistoricalCoverageStatus.fromString('UNKNOWN_STRING'), HistoricalCoverageStatus.complete);

      expect(HistoricalCoverageStatus.complete.displayName, 'Authoritative Ledger');
      expect(HistoricalCoverageStatus.reconstructedPartial.displayName, 'Reconstructed Ledger');
      expect(HistoricalCoverageStatus.unavailable.displayName, 'Unavailable History');
    });

    test('PocketOpeningBalanceModel parses JSON and serializes back correctly', () {
      final json = {
        'id': 'ob-001',
        'pocketId': 'pocket-101',
        'amount': 2500000.0,
        'currency': 'IDR',
        'effectiveDate': '2026-01-01',
        'notes': 'Starting balance',
      };

      final ob = PocketOpeningBalanceModel.fromJson(json);

      expect(ob.id, 'ob-001');
      expect(ob.pocketId, 'pocket-101');
      expect(ob.amount, 2500000.0);
      expect(ob.currency, 'IDR');
      expect(ob.effectiveDate.year, 2026);
      expect(ob.notes, 'Starting balance');

      final map = ob.toJson();
      expect(map['amount'], 2500000.0);
      expect(map['currency'], 'IDR');
      expect(map['effectiveDate'], '2026-01-01');
      expect(map['notes'], 'Starting balance');
    });
  });

  group('HistoricalBalanceScreen Widget Tests', () {
    testWidgets('Renders HistoricalBalanceScreen and range selector buttons', (tester) async {
      final testPockets = [
        const Pocket(id: 'p1', name: 'BCA Main', type: PocketType.bank, balance: 5000000, currency: 'IDR'),
        const Pocket(id: 'p2', name: 'GoPay', type: PocketType.ewallet, balance: 250000, currency: 'IDR'),
      ];

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: HistoricalBalanceScreen(
              initialPocket: testPockets.first,
              allPockets: testPockets,
              autoFetch: false,
            ),
          ),
        ),
      );

      // Verify header and controls exist
      expect(find.text('Historical Balances'), findsOneWidget);
      expect(find.byKey(const ValueKey('pocket_selector_dropdown')), findsOneWidget);
      expect(find.byKey(const ValueKey('range_30D')), findsOneWidget);
      expect(find.byKey(const ValueKey('range_3M')), findsOneWidget);
      expect(find.byKey(const ValueKey('range_6M')), findsOneWidget);
      expect(find.byKey(const ValueKey('range_1Y')), findsOneWidget);
      expect(find.byKey(const ValueKey('range_YTD')), findsOneWidget);
    });
  });
}
