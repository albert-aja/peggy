import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/investment_models.dart';
import 'package:peggy/domain/services/investment_portfolio_service.dart';
import 'package:peggy/presentation/screens/investment_portfolio_screen.dart';
import 'package:peggy/presentation/widgets/portfolio_dashboard_card.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late AppDatabase dbHelper;

  final testHoldings = [
    InvestmentHolding(
      id: 'h_bbca',
      userId: 'test_user',
      symbol: 'BBCA',
      name: 'Bank Central Asia Tbk',
      assetType: AssetType.stock,
      sharesQuantity: 500,
      avgBuyPrice: 9800.0,
      currency: 'IDR',
      createdAt: DateTime(2026, 10, 1),
      updatedAt: DateTime(2026, 10, 1),
    ),
  ];

  final testWatchlist = [
    WatchlistItem(
      id: 'w_bbri',
      userId: 'test_user',
      symbol: 'BBRI',
      name: 'Bank Rakyat Indonesia',
      assetType: AssetType.stock,
      targetBuyPrice: 4700.0,
      isPinned: true,
      currency: 'IDR',
      createdAt: DateTime(2026, 10, 1),
    ),
  ];

  setUp(() async {
    dbHelper = AppDatabase();
    await dbHelper.initInMemory();
    await InvestmentPortfolioService().seedDemoDataIfEmpty();
  });

  tearDown(() async {
    await dbHelper.close();
  });

  Widget buildTestableWidget(Widget child) {
    return MaterialApp(
      theme: ThemeData.dark(),
      home: child,
    );
  }

  group('InvestmentPortfolioScreen Widget Tests', () {
    testWidgets('Renders app bar, tabs, and hero NAV card', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(500, 1000));

      await tester.pumpWidget(buildTestableWidget(InvestmentPortfolioScreen(
        initialHoldings: testHoldings,
        initialWatchlist: testWatchlist,
      )));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // App bar title
      expect(find.text('Investment & Watchlist'), findsOneWidget);

      // Tabs: verify 3 tabs exist
      expect(find.byType(Tab), findsNWidgets(3));

      // Hero Card elements
      expect(find.text('Total Net Asset Value (NAV)'), findsOneWidget);
      expect(find.text('Total Capital Invested'), findsOneWidget);
      expect(find.text('Unrealized Profit/Loss'), findsOneWidget);

      // Filter chips
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Stocks'), findsOneWidget);
      expect(find.text('Crypto'), findsOneWidget);
      expect(find.text('Funds'), findsOneWidget);
      expect(find.text('Gold'), findsOneWidget);

      // Floating action button
      expect(find.text('Add Position'), findsOneWidget);
    });

    testWidgets('Tapping Watchlist tab switches to watchlist and shows tracked items', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(500, 1000));

      await tester.pumpWidget(buildTestableWidget(InvestmentPortfolioScreen(
        initialHoldings: testHoldings,
        initialWatchlist: testWatchlist,
      )));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Tap on 2nd tab (Watchlist)
      await tester.tap(find.byType(Tab).at(1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Verify Watchlist section is visible
      expect(find.textContaining('Tracked Assets'), findsOneWidget);
      expect(find.text('Add Ticker'), findsOneWidget);
    });

    testWidgets('Tapping Allocation & Risk tab displays diversification breakdown', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(500, 1000));

      await tester.pumpWidget(buildTestableWidget(InvestmentPortfolioScreen(
        initialHoldings: testHoldings,
        initialWatchlist: testWatchlist,
      )));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Tap on 3rd tab (Allocation & Risk)
      await tester.tap(find.byType(Tab).at(2));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Verify allocation elements
      expect(find.text('Asset Class Allocation'), findsOneWidget);
      expect(find.textContaining('Concentration Risk'), findsOneWidget);
    });

    testWidgets('PortfolioDashboardCard renders cleanly with NAV and mini tickers', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(500, 1000));

      const testSummary = PortfolioSummary(
        totalValueIdr: 5000000,
        totalInvestedIdr: 4900000,
        totalUnrealizedPnLIdr: 100000,
        totalReturnPct: 2.04,
        dailyChangeIdr: 50000,
        dailyChangePct: 1.0,
        allocationByType: {AssetType.stock: 5000000},
        allocationPctByType: {AssetType.stock: 100},
        holdingsCount: 1,
      );

      await tester.pumpWidget(buildTestableWidget(const Scaffold(
        body: PortfolioDashboardCard(
          initialSummary: testSummary,
        ),
      )));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Stock & Crypto Portfolio'), findsOneWidget);
      expect(find.textContaining('total'), findsOneWidget);
    });
  });
}
