import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';
import 'package:peggy/data/models/currency_history_models.dart';
import 'package:peggy/domain/services/currency_exchange_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/currency_detail_screen.dart';
import 'package:peggy/presentation/screens/currency_exchange_screen.dart';
import 'package:peggy/presentation/widgets/currency_historical_chart.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(
      envString:
          'API_BASE_URL=http://localhost:8080\nSUPABASE_URL=http://localhost:54321\nSUPABASE_ANON_KEY=mock-key',
    );
  });

  group('CurrencyHistoryPoint & CurrencyTimeframe Models', () {
    test('Timeframe metadata is correctly defined', () {
      expect(CurrencyTimeframe.day.label, '1D');
      expect(CurrencyTimeframe.day.days, 1);
      expect(CurrencyTimeframe.day.dataPoints, 24);

      expect(CurrencyTimeframe.week.label, '1W');
      expect(CurrencyTimeframe.week.days, 7);
      expect(CurrencyTimeframe.week.dataPoints, 7);

      expect(CurrencyTimeframe.month.label, '1M');
      expect(CurrencyTimeframe.month.days, 30);
      expect(CurrencyTimeframe.month.dataPoints, 30);

      expect(CurrencyTimeframe.year.label, '1Y');
      expect(CurrencyTimeframe.year.days, 365);
    });

    test('CurrencyHistoryPoint JSON serialization', () {
      final now = DateTime(2026, 10, 23, 12, 0);
      final point = CurrencyHistoryPoint(
        date: now,
        rate: 15850.5,
        overlayRate: 1.085,
      );

      final json = point.toJson();
      final restored = CurrencyHistoryPoint.fromJson(json);

      expect(restored.date, now);
      expect(restored.rate, 15850.5);
      expect(restored.overlayRate, 1.085);
    });
  });

  group('CurrencyTrendAnalysis & Volatility Calculations', () {
    test('Computes accurate trend statistics, moving averages, and volatility tier', () {
      final now = DateTime(2026, 10, 23, 12, 0);
      // Construct 7 history points: simulating gradual appreciation of USD against IDR
      final history = <CurrencyHistoryPoint>[
        CurrencyHistoryPoint(date: now.subtract(const Duration(days: 6)), rate: 15500.0),
        CurrencyHistoryPoint(date: now.subtract(const Duration(days: 5)), rate: 15550.0),
        CurrencyHistoryPoint(date: now.subtract(const Duration(days: 4)), rate: 15600.0),
        CurrencyHistoryPoint(date: now.subtract(const Duration(days: 3)), rate: 15650.0),
        CurrencyHistoryPoint(date: now.subtract(const Duration(days: 2)), rate: 15700.0),
        CurrencyHistoryPoint(date: now.subtract(const Duration(days: 1)), rate: 15750.0),
        CurrencyHistoryPoint(date: now, rate: 15800.0),
      ];

      final analysis = CurrencyTrendAnalysis.compute(
        base: 'USD',
        target: 'IDR',
        history: history,
        currentSpotRate: 15800.0,
      );

      expect(analysis.currentRate, 15800.0);
      expect(analysis.minRate, 15500.0);
      expect(analysis.maxRate, 15800.0);
      expect(analysis.averageRate, closeTo(15650.0, 0.01));

      // Day change: (15800 - 15750) / 15750 * 100 ~ +0.317%
      expect(analysis.changeDay, closeTo(0.317, 0.05));

      // Week change: (15800 - 15500) / 15500 * 100 ~ +1.935%
      expect(analysis.changeWeek, closeTo(1.935, 0.05));

      // Trend direction should be Bullish due to week gain > 0.35%
      expect(analysis.trendDirection, TrendDirection.bullish);

      // SMA 7 calculation
      expect(analysis.sma7, closeTo(15650.0, 0.01));

      // Volatility tier
      expect(analysis.volatilityPercent, greaterThan(0));
      expect(analysis.volatilityLevel, isNotNull);

      // Diagnostic insight generated
      expect(analysis.summaryInsight, contains('IDR is strengthening against USD'));
    });

    test('Handles single-point or empty history gracefully', () {
      final emptyAnalysis = CurrencyTrendAnalysis.compute(
        base: 'USD',
        target: 'IDR',
        history: [],
        currentSpotRate: 15850.0,
      );

      expect(emptyAnalysis.currentRate, 15850.0);
      expect(emptyAnalysis.volatilityLevel, VolatilityLevel.low);
      expect(emptyAnalysis.trendDirection, TrendDirection.neutral);
      expect(emptyAnalysis.changeWeek, 0.0);
    });

    test('VolatilityLevel threshold categorization', () {
      expect(VolatilityLevel.fromPercent(0.002), VolatilityLevel.low);
      expect(VolatilityLevel.fromPercent(0.009), VolatilityLevel.moderate);
      expect(VolatilityLevel.fromPercent(0.035), VolatilityLevel.high);
    });
  });

  group('Favorites Watchlist & Smart Base Auto-Detection', () {
    late CurrencyExchangeService service;

    setUp(() {
      service = CurrencyExchangeService();
    });

    test('Favorites watchlist toggles and updates notifier', () async {
      await service.setFavorites(['USD', 'EUR']);
      expect(await service.isFavorite('USD'), isTrue);
      expect(await service.isFavorite('EUR'), isTrue);
      expect(await service.isFavorite('JPY'), isFalse);

      // Toggle JPY to favorite
      final isNowFav = await service.toggleFavorite('JPY');
      expect(isNowFav, isTrue);
      expect(await service.isFavorite('JPY'), isTrue);
      expect(service.favoritesNotifier.value.contains('JPY'), isTrue);

      // Toggle JPY off
      final isNowUnfav = await service.toggleFavorite('JPY');
      expect(isNowUnfav, isFalse);
      expect(await service.isFavorite('JPY'), isFalse);
    });

    test('Smart base currency auto-detection returns valid result', () async {
      final result = await service.detectSmartBaseCurrency();
      expect(result.currency, isNotEmpty);
      expect(result.source, isNotEmpty);
      expect(result.description, isNotEmpty);

      // Test manual saved override
      await service.setSavedBaseCurrency('SGD');
      final overridden = await service.detectSmartBaseCurrency();
      expect(overridden.currency, 'SGD');
      expect(overridden.source, 'preference');
    });

    test('Historical rates generation yields accurate series matching spot rate', () async {
      final points = await service.getHistoricalRates(
        base: 'USD',
        target: 'IDR',
        timeframe: CurrencyTimeframe.week,
        overlayCurrency: 'EUR',
      );

      expect(points.length, CurrencyTimeframe.week.dataPoints);
      // Latest point should match current spot rate
      final currentSpot = service.getExchangeRate('USD', 'IDR');
      expect(points.last.rate, closeTo(currentSpot, 0.0001));
      // Overlay rate is populated
      expect(points.last.overlayRate, isNotNull);
      expect(points.first.date.isBefore(points.last.date), isTrue);
    });
  });

  group('CurrencyDetailScreen Widget Tests', () {
    Widget createDetailWidget({
      String currencyCode = 'USD',
      String baseCurrency = 'IDR',
    }) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<ThemeProvider>.value(value: ThemeProvider()),
        ],
        child: MaterialApp(
          home: CurrencyDetailScreen(
            currencyCode: currencyCode,
            baseCurrency: baseCurrency,
          ),
        ),
      );
    }

    testWidgets('Renders CurrencyDetailScreen with hero rate, timeframe chips, and charts', (tester) async {
      await tester.pumpWidget(createDetailWidget());
      await tester.pumpAndSettle();

      // Verify AppBar and Hero Card
      expect(find.text('🇺🇸 USD / 🇮🇩 IDR'), findsOneWidget);
      expect(find.byIcon(Icons.swap_horiz), findsOneWidget);
      expect(find.byType(CurrencyHistoricalChart), findsOneWidget);

      // Verify Timeframe chips
      expect(find.text('1D'), findsOneWidget);
      expect(find.text('1W'), findsOneWidget);
      expect(find.text('1M'), findsOneWidget);
      expect(find.text('1Y'), findsOneWidget);

      // Verify % Change breakdown tiles
      expect(find.text('1 Day (24h)'), findsOneWidget);
      expect(find.text('1 Week (7d)'), findsOneWidget);
      expect(find.text('1 Month (30d)'), findsOneWidget);

      // Verify Trend Analysis & Volatility Card
      expect(find.text('Trend Analysis & Volatility Indicator'), findsOneWidget);
      expect(find.text('Peggy Currency Diagnostic'), findsOneWidget);

      // Verify Convert action button at bottom
      expect(find.text('Convert USD to IDR'), findsOneWidget);
    });

    testWidgets('Timeframe selection changes active timeframe and updates chart', (tester) async {
      await tester.pumpWidget(createDetailWidget());
      await tester.pumpAndSettle();

      // Tap 1M chip
      final monthChip = find.text('1M');
      expect(monthChip, findsOneWidget);
      await tester.tap(monthChip);
      await tester.pumpAndSettle();

      expect(find.text('Historical Performance (1M)'), findsOneWidget);
    });

    testWidgets('Invert pair button swaps base and target currencies', (tester) async {
      await tester.pumpWidget(createDetailWidget(currencyCode: 'USD', baseCurrency: 'IDR'));
      await tester.pumpAndSettle();

      final swapBtn = find.byTooltip('Invert Pair');
      expect(swapBtn, findsOneWidget);
      await tester.tap(swapBtn);
      await tester.pumpAndSettle();

      // Now target is IDR, base is USD
      expect(find.text('Convert IDR to USD'), findsOneWidget);
    });

    testWidgets('Tapping star button toggles favorite watchlist status', (tester) async {
      await tester.pumpWidget(createDetailWidget(currencyCode: 'EUR', baseCurrency: 'USD'));
      await tester.pumpAndSettle();

      // Find star icon in AppBar
      final starBtn = find.byType(IconButton).first;
      await tester.tap(starBtn);
      await tester.pumpAndSettle();

      // SnackBar displayed
      expect(find.byType(SnackBar), findsOneWidget);
    });
  });

  group('CurrencyExchangeScreen Watchlist & Smart Base Integration', () {
    Widget createExchangeWidget() {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<ThemeProvider>.value(value: ThemeProvider()),
        ],
        child: const MaterialApp(
          home: CurrencyExchangeScreen(),
        ),
      );
    }

    testWidgets('Renders calculator link to historical chart and live rates watchlist', (tester) async {
      await tester.pumpWidget(createExchangeWidget());
      await tester.pumpAndSettle();

      // Calculator tab should have the detail action button
      expect(
        find.text('View Historical Chart & Trend Analysis (USD / IDR)'),
        findsOneWidget,
      );

      // Switch to Live Rates tab
      final ratesTab = find.text('Live Rates');
      await tester.tap(ratesTab);
      await tester.pumpAndSettle();

      // Verify Smart Base indicator banner or chip
      expect(find.byIcon(Icons.auto_awesome), findsOneWidget);

      // Verify Pinned Watchlist section
      expect(find.text('Pinned Watchlist'), findsOneWidget);
    });
  });
}
