import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/investment_models.dart';
import 'package:peggy/domain/services/investment_portfolio_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late InvestmentPortfolioService service;
  late AppDatabase dbHelper;

  setUp(() async {
    dbHelper = AppDatabase();
    await dbHelper.initInMemory();
    service = InvestmentPortfolioService();
  });

  tearDown(() async {
    await dbHelper.close();
  });

  group('InvestmentPortfolioService Seed & CRUD Tests', () {
    test('seedDemoDataIfEmpty creates demo holdings and watchlist items', () async {
      await service.seedDemoDataIfEmpty(userId: 'test_user');

      final holdings = await service.getHoldings(userId: 'test_user');
      expect(holdings.length, equals(3));
      expect(holdings.any((h) => h.symbol == 'BBCA'), isTrue);
      expect(holdings.any((h) => h.symbol == 'BTC'), isTrue);
      expect(holdings.any((h) => h.symbol == 'XAU'), isTrue);

      final watchlist = await service.getWatchlist(userId: 'test_user');
      expect(watchlist.length, greaterThanOrEqualTo(3));
      expect(watchlist.any((w) => w.symbol == 'BBRI'), isTrue);
    });

    test('saveHolding and getHoldings persist and retrieve correctly', () async {
      final now = DateTime.now();
      final holding = InvestmentHolding(
        id: 'h_test_1',
        userId: 'test_user',
        symbol: 'TLKM',
        name: 'Telkom Indonesia Tbk',
        assetType: AssetType.stock,
        sharesQuantity: 1000,
        avgBuyPrice: 2900.0,
        currency: 'IDR',
        createdAt: now,
        updatedAt: now,
      );

      await service.saveHolding(holding);
      final list = await service.getHoldings(userId: 'test_user');

      expect(list.length, equals(1));
      expect(list.first.symbol, equals('TLKM'));
      expect(list.first.sharesQuantity, equals(1000));
      expect(list.first.avgBuyPrice, equals(2900.0));
    });

    test('deleteHolding cascades and removes holding and lots', () async {
      final now = DateTime.now();
      final holding = InvestmentHolding(
        id: 'h_del',
        userId: 'test_user',
        symbol: 'GOTO',
        name: 'GoTo Gojek Tokopedia',
        assetType: AssetType.stock,
        sharesQuantity: 5000,
        avgBuyPrice: 65.0,
        currency: 'IDR',
        createdAt: now,
        updatedAt: now,
      );

      await service.saveHolding(holding);

      final lot = InvestmentLotTransaction(
        id: 'lot_del',
        holdingId: 'h_del',
        userId: 'test_user',
        type: LotTransactionType.buy,
        date: now,
        quantity: 5000,
        pricePerUnit: 65.0,
        createdAt: now,
      );
      await service.recordLotTransaction(lot, holding: holding);

      expect((await service.getHoldings(userId: 'test_user')).length, equals(1));
      expect((await service.getTransactionsForHolding('h_del')).length, equals(1));

      await service.deleteHolding('h_del');

      expect((await service.getHoldings(userId: 'test_user')).isEmpty, isTrue);
      expect((await service.getTransactionsForHolding('h_del')).isEmpty, isTrue);
    });
  });

  group('Weighted-Average Cost Basis Recalculation Engine', () {
    test('Buy lot correctly updates quantity and recalculates weighted average price', () async {
      final now = DateTime.now();

      // Initial: 100 shares @ Rp 10.000 = Rp 1.000.000 cost
      final initialHolding = InvestmentHolding(
        id: 'h_avg',
        userId: 'test_user',
        symbol: 'ASII',
        name: 'Astra International',
        assetType: AssetType.stock,
        sharesQuantity: 100,
        avgBuyPrice: 10000.0,
        currency: 'IDR',
        createdAt: now,
        updatedAt: now,
      );
      await service.saveHolding(initialHolding);

      // Add second lot: 100 shares @ Rp 12.000 with Rp 0 fee
      // Total cost = 1.000.000 + 1.200.000 = 2.200.000 for 200 shares
      // Expected new average price = Rp 11.000
      final buyLot = InvestmentLotTransaction(
        id: 'lot_buy_2',
        holdingId: 'h_avg',
        userId: 'test_user',
        type: LotTransactionType.buy,
        date: now,
        quantity: 100,
        pricePerUnit: 12000.0,
        fee: 0.0,
        createdAt: now,
      );

      final updated = await service.recordLotTransaction(buyLot, holding: initialHolding);

      expect(updated.sharesQuantity, equals(200.0));
      expect(updated.avgBuyPrice, equals(11000.0));

      final persisted = await service.getHoldings(userId: 'test_user');
      expect(persisted.first.sharesQuantity, equals(200.0));
      expect(persisted.first.avgBuyPrice, equals(11000.0));
    });

    test('Sell lot reduces share count while keeping average cost basis constant', () async {
      final now = DateTime.now();

      final holding = InvestmentHolding(
        id: 'h_sell',
        userId: 'test_user',
        symbol: 'BMRI',
        name: 'Bank Mandiri',
        assetType: AssetType.stock,
        sharesQuantity: 200,
        avgBuyPrice: 6500.0,
        currency: 'IDR',
        createdAt: now,
        updatedAt: now,
      );
      await service.saveHolding(holding);

      // Sell 50 shares
      final sellLot = InvestmentLotTransaction(
        id: 'lot_sell_1',
        holdingId: 'h_sell',
        userId: 'test_user',
        type: LotTransactionType.sell,
        date: now,
        quantity: 50,
        pricePerUnit: 7000.0,
        fee: 5000.0,
        createdAt: now,
      );

      final updated = await service.recordLotTransaction(sellLot, holding: holding);

      expect(updated.sharesQuantity, equals(150.0));
      expect(updated.avgBuyPrice, equals(6500.0)); // Unchanged
    });
  });

  group('Watchlist & Price Alerts Engine', () {
    test('addToWatchlist, togglePinned and updateAlert work correctly', () async {
      final item = WatchlistItem(
        id: 'w_test',
        userId: 'test_user',
        symbol: 'SOL',
        name: 'Solana',
        assetType: AssetType.crypto,
        targetBuyPrice: 150.0,
        targetSellPrice: 200.0,
        isPinned: false,
        currency: 'USD',
        createdAt: DateTime.now(),
      );

      await service.addToWatchlist(item);
      var list = await service.getWatchlist(userId: 'test_user');
      expect(list.length, equals(1));
      expect(list.first.isPinned, isFalse);

      await service.toggleWatchlistPinned('w_test', true);
      list = await service.getWatchlist(userId: 'test_user');
      expect(list.first.isPinned, isTrue);

      await service.updateWatchlistAlert('w_test', targetBuyPrice: 140.0, targetSellPrice: 220.0);
      list = await service.getWatchlist(userId: 'test_user');
      expect(list.first.targetBuyPrice, equals(140.0));
      expect(list.first.targetSellPrice, equals(220.0));
    });

    test('checkPriceAlerts identifies triggered price threshold targets', () async {
      final item = WatchlistItem(
        id: 'w_alert',
        userId: 'test_user',
        symbol: 'BTC',
        name: 'Bitcoin',
        assetType: AssetType.crypto,
        targetBuyPrice: 65000.0,
        isPinned: true,
        alertTriggered: false,
        currency: 'USD',
        createdAt: DateTime.now(),
      );
      await service.addToWatchlist(item);

      // Quote has dropped below target buy price (e.g. 64,000 <= 65,000)
      final quote = AssetPriceQuote(
        symbol: 'BTC',
        name: 'Bitcoin',
        assetType: AssetType.crypto,
        currentPrice: 64000.0,
        change24hPct: -2.5,
        change24hAmount: -1600.0,
        high24h: 66000.0,
        low24h: 63500.0,
        currency: 'USD',
        sparkline: [66000, 65000, 64000],
        lastUpdated: DateTime.now(),
      );

      final triggered = await service.checkPriceAlerts([item], {'BTC': quote});
      expect(triggered.length, equals(1));
      expect(triggered.first.symbol, equals('BTC'));

      // Verify in DB that alert_triggered is now 1
      final refreshed = await service.getWatchlist(userId: 'test_user');
      expect(refreshed.first.alertTriggered, isTrue);
    });
  });

  group('Portfolio Analytics & Valuation Calculation', () {
    test('calculateSummary handles multi-currency assets and allocation breakdown', () {
      final now = DateTime.now();

      // 1. IDR Stock: 100 shares BBCA @ 10,000 = 1,000,000
      final stockHolding = InvestmentHolding(
        id: 'h_1',
        userId: 'test_user',
        symbol: 'BBCA',
        name: 'Bank Central Asia',
        assetType: AssetType.stock,
        sharesQuantity: 100,
        avgBuyPrice: 10000.0,
        currency: 'IDR',
        createdAt: now,
        updatedAt: now,
      );

      // 2. USD Crypto: 0.1 BTC @ $60,000 = $6,000
      final cryptoHolding = InvestmentHolding(
        id: 'h_2',
        userId: 'test_user',
        symbol: 'BTC',
        name: 'Bitcoin',
        assetType: AssetType.crypto,
        sharesQuantity: 0.1,
        avgBuyPrice: 60000.0,
        currency: 'USD',
        createdAt: now,
        updatedAt: now,
      );

      final stockQuote = AssetPriceQuote(
        symbol: 'BBCA',
        name: 'Bank Central Asia',
        assetType: AssetType.stock,
        currentPrice: 11000.0, // +10% gain
        change24hPct: 2.0,
        change24hAmount: 200.0,
        high24h: 11100.0,
        low24h: 10900.0,
        currency: 'IDR',
        sparkline: [10000, 11000],
        lastUpdated: now,
      );

      final cryptoQuote = AssetPriceQuote(
        symbol: 'BTC',
        name: 'Bitcoin',
        assetType: AssetType.crypto,
        currentPrice: 70000.0, // +16.6% gain
        change24hPct: 3.0,
        change24hAmount: 2000.0,
        high24h: 71000.0,
        low24h: 69000.0,
        currency: 'USD',
        sparkline: [60000, 70000],
        lastUpdated: now,
      );

      // USD rate = 15,000 IDR for simple testing
      final summary = service.calculateSummary(
        [stockHolding, cryptoHolding],
        {'BBCA': stockQuote, 'BTC': cryptoQuote},
        usdToIdrRate: 15000.0,
      );

      // Stock:
      // invested = 100 * 10,000 = 1,000,000 IDR
      // current = 100 * 11,000 = 1,100,000 IDR
      // Crypto:
      // invested = 0.1 * 60,000 * 15,000 = 90,000,000 IDR
      // current = 0.1 * 70,000 * 15,000 = 105,000,000 IDR
      // Total Invested = 91,000,000 IDR
      // Total Current = 106,100,000 IDR
      expect(summary.totalInvestedIdr, equals(91000000.0));
      expect(summary.totalValueIdr, equals(106100000.0));
      expect(summary.totalUnrealizedPnLIdr, equals(15100000.0));
      expect(summary.isProfitable, isTrue);

      // Check allocation percentages
      expect(summary.allocationPctByType[AssetType.crypto]!, greaterThan(90.0));
      expect(summary.allocationPctByType[AssetType.stock]!, lessThan(10.0));
      expect(summary.hasHighConcentrationRisk, isTrue);
    });
  });
}
