import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/investment_models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Service managing stock, crypto, and mutual fund holdings, watchlists, market quotes,
/// and weighted-average cost basis recalculations.
class InvestmentPortfolioService {
  static final InvestmentPortfolioService _instance = InvestmentPortfolioService._internal();
  factory InvestmentPortfolioService() => _instance;
  InvestmentPortfolioService._internal();

  final AppDatabase _dbHelper = AppDatabase();
  static const double defaultUsdToIdrRate = 15850.0;

  /// Default asset catalog with market metadata for quick addition.
  static const List<AssetCatalogItem> presetCatalog = [
    // IDX Equities
    AssetCatalogItem(
      symbol: 'BBCA',
      name: 'Bank Central Asia Tbk',
      assetType: AssetType.stock,
      currency: 'IDR',
      defaultPrice: 10150.0,
      exchangeOrPlatform: 'IDX (Indonesia)',
    ),
    AssetCatalogItem(
      symbol: 'BBRI',
      name: 'Bank Rakyat Indonesia Tbk',
      assetType: AssetType.stock,
      currency: 'IDR',
      defaultPrice: 4820.0,
      exchangeOrPlatform: 'IDX (Indonesia)',
    ),
    AssetCatalogItem(
      symbol: 'TLKM',
      name: 'Telkom Indonesia Tbk',
      assetType: AssetType.stock,
      currency: 'IDR',
      defaultPrice: 2940.0,
      exchangeOrPlatform: 'IDX (Indonesia)',
    ),
    AssetCatalogItem(
      symbol: 'ASII',
      name: 'Astra International Tbk',
      assetType: AssetType.stock,
      currency: 'IDR',
      defaultPrice: 5150.0,
      exchangeOrPlatform: 'IDX (Indonesia)',
    ),
    AssetCatalogItem(
      symbol: 'BMRI',
      name: 'Bank Mandiri Tbk',
      assetType: AssetType.stock,
      currency: 'IDR',
      defaultPrice: 6700.0,
      exchangeOrPlatform: 'IDX (Indonesia)',
    ),
    AssetCatalogItem(
      symbol: 'ICBP',
      name: 'Indofood CBP Sukses Makmur Tbk',
      assetType: AssetType.stock,
      currency: 'IDR',
      defaultPrice: 11450.0,
      exchangeOrPlatform: 'IDX (Indonesia)',
    ),

    // US Equities (USD)
    AssetCatalogItem(
      symbol: 'NVDA',
      name: 'NVIDIA Corporation',
      assetType: AssetType.stock,
      currency: 'USD',
      defaultPrice: 138.25,
      exchangeOrPlatform: 'NASDAQ (USA)',
    ),
    AssetCatalogItem(
      symbol: 'AAPL',
      name: 'Apple Inc.',
      assetType: AssetType.stock,
      currency: 'USD',
      defaultPrice: 228.50,
      exchangeOrPlatform: 'NASDAQ (USA)',
    ),
    AssetCatalogItem(
      symbol: 'MSFT',
      name: 'Microsoft Corporation',
      assetType: AssetType.stock,
      currency: 'USD',
      defaultPrice: 425.10,
      exchangeOrPlatform: 'NASDAQ (USA)',
    ),
    AssetCatalogItem(
      symbol: 'TSLA',
      name: 'Tesla Inc.',
      assetType: AssetType.stock,
      currency: 'USD',
      defaultPrice: 218.80,
      exchangeOrPlatform: 'NASDAQ (USA)',
    ),

    // Crypto Assets
    AssetCatalogItem(
      symbol: 'BTC',
      name: 'Bitcoin',
      assetType: AssetType.crypto,
      currency: 'USD',
      defaultPrice: 68450.0,
      exchangeOrPlatform: 'Global Crypto',
    ),
    AssetCatalogItem(
      symbol: 'ETH',
      name: 'Ethereum',
      assetType: AssetType.crypto,
      currency: 'USD',
      defaultPrice: 2620.0,
      exchangeOrPlatform: 'Global Crypto',
    ),
    AssetCatalogItem(
      symbol: 'SOL',
      name: 'Solana',
      assetType: AssetType.crypto,
      currency: 'USD',
      defaultPrice: 174.50,
      exchangeOrPlatform: 'Global Crypto',
    ),
    AssetCatalogItem(
      symbol: 'BNB',
      name: 'BNB Chain',
      assetType: AssetType.crypto,
      currency: 'USD',
      defaultPrice: 595.0,
      exchangeOrPlatform: 'Global Crypto',
    ),

    // Mutual Funds & SBN
    AssetCatalogItem(
      symbol: 'RDPU_MANDIRI',
      name: 'Mandiri Pasar Uang Utama',
      assetType: AssetType.mutualFund,
      currency: 'IDR',
      defaultPrice: 1625.0,
      exchangeOrPlatform: 'Reksadana (Bibit/Bareksa)',
    ),
    AssetCatalogItem(
      symbol: 'RDPT_SUKUK',
      name: 'Sucorinvest Sukuk Syariah',
      assetType: AssetType.mutualFund,
      currency: 'IDR',
      defaultPrice: 1480.0,
      exchangeOrPlatform: 'Reksadana (Bibit/Bareksa)',
    ),

    // Gold Commodities
    AssetCatalogItem(
      symbol: 'XAU',
      name: 'Emas Logam Mulia Antam (per gram)',
      assetType: AssetType.goldCommodity,
      currency: 'IDR',
      defaultPrice: 1520000.0,
      exchangeOrPlatform: 'Antam / Pegadaian',
    ),
  ];

  /// Retrieve all investment holdings for a user.
  Future<List<InvestmentHolding>> getHoldings({String userId = 'default_user'}) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'local_investment_holdings',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'updated_at DESC',
    );

    return rows.map((r) => InvestmentHolding.fromMap(r)).toList();
  }

  /// Save or update an investment holding.
  Future<InvestmentHolding> saveHolding(InvestmentHolding holding) async {
    final db = await _dbHelper.database;
    await db.insert(
      'local_investment_holdings',
      holding.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return holding;
  }

  /// Delete a holding and its associated transaction lots.
  Future<void> deleteHolding(String holdingId) async {
    final db = await _dbHelper.database;
    await db.delete(
      'local_investment_transactions',
      where: 'holding_id = ?',
      whereArgs: [holdingId],
    );
    await db.delete(
      'local_investment_holdings',
      where: 'id = ?',
      whereArgs: [holdingId],
    );
  }

  /// Record an individual buy or sell lot transaction and recalculate the holding's
  /// weighted-average buy price and position size.
  Future<InvestmentHolding> recordLotTransaction(
    InvestmentLotTransaction lotTx, {
    required InvestmentHolding holding,
  }) async {
    final db = await _dbHelper.database;

    // 1. Record the lot transaction
    await db.insert(
      'local_investment_transactions',
      lotTx.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    // 2. Recalculate holding quantity and weighted-average cost basis
    double updatedShares = holding.sharesQuantity;
    double updatedAvgPrice = holding.avgBuyPrice;

    if (lotTx.type == LotTransactionType.buy) {
      final oldTotalCost = holding.sharesQuantity * holding.avgBuyPrice;
      final newLotTotalCost = (lotTx.quantity * lotTx.pricePerUnit) + lotTx.fee;
      updatedShares = holding.sharesQuantity + lotTx.quantity;

      if (updatedShares > 0) {
        updatedAvgPrice = (oldTotalCost + newLotTotalCost) / updatedShares;
      }
    } else if (lotTx.type == LotTransactionType.sell) {
      updatedShares = max(0.0, holding.sharesQuantity - lotTx.quantity);
      // Cost basis per unit remains unchanged on partial sales
    }

    final updatedHolding = holding.copyWith(
      sharesQuantity: updatedShares,
      avgBuyPrice: updatedAvgPrice,
      updatedAt: DateTime.now(),
    );

    await saveHolding(updatedHolding);
    return updatedHolding;
  }

  /// Get lot history for an asset holding.
  Future<List<InvestmentLotTransaction>> getTransactionsForHolding(String holdingId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'local_investment_transactions',
      where: 'holding_id = ?',
      whereArgs: [holdingId],
      orderBy: 'date DESC',
    );
    return rows.map((r) => InvestmentLotTransaction.fromMap(r)).toList();
  }

  /// Retrieve watchlist items for a user.
  Future<List<WatchlistItem>> getWatchlist({String userId = 'default_user'}) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'local_investment_watchlist',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'is_pinned DESC, created_at DESC',
    );
    return rows.map((r) => WatchlistItem.fromMap(r)).toList();
  }

  /// Add an item to watchlist.
  Future<WatchlistItem> addToWatchlist(WatchlistItem item) async {
    final db = await _dbHelper.database;
    await db.insert(
      'local_investment_watchlist',
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return item;
  }

  /// Remove item from watchlist.
  Future<void> removeFromWatchlist(String id) async {
    final db = await _dbHelper.database;
    await db.delete(
      'local_investment_watchlist',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Toggle pinned status for a watchlist item.
  Future<void> toggleWatchlistPinned(String id, bool isPinned) async {
    final db = await _dbHelper.database;
    await db.update(
      'local_investment_watchlist',
      {'is_pinned': isPinned ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Update target price alerts for a watchlist item.
  Future<void> updateWatchlistAlert(
    String id, {
    double? targetBuyPrice,
    double? targetSellPrice,
  }) async {
    final db = await _dbHelper.database;
    await db.update(
      'local_investment_watchlist',
      {
        'target_buy_price': targetBuyPrice,
        'target_sell_price': targetSellPrice,
        'alert_triggered': 0, // Reset alert trigger state on edit
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Generate or retrieve market quotes for a list of symbols with realistic 7-day sparklines.
  Map<String, AssetPriceQuote> getQuotesForSymbols(List<String> symbols) {
    final quotes = <String, AssetPriceQuote>{};
    for (final sym in symbols) {
      quotes[sym] = _generateQuoteForSymbol(sym);
    }
    return quotes;
  }

  /// Helper to generate a realistic price quote with historical sparkline points.
  AssetPriceQuote _generateQuoteForSymbol(String symbol) {
    // Check preset catalog first
    AssetCatalogItem? catalogItem;
    for (final item in presetCatalog) {
      if (item.symbol.toUpperCase() == symbol.toUpperCase()) {
        catalogItem = item;
        break;
      }
    }

    final now = DateTime.now();
    final name = catalogItem?.name ?? symbol;
    final assetType = catalogItem?.assetType ?? AssetType.stock;
    final currency = catalogItem?.currency ?? 'IDR';
    final basePrice = catalogItem?.defaultPrice ?? 10000.0;

    // Deterministic pseudo-random seed based on symbol
    final seed = symbol.codeUnits.fold<int>(0, (acc, c) => acc + c);
    final rng = Random(seed + now.day);

    final change24hPct = ((rng.nextDouble() * 8.0) - 3.5); // between -3.5% and +4.5%
    final currentPrice = basePrice * (1.0 + (change24hPct / 100.0));
    final change24hAmount = currentPrice - basePrice;

    // Generate 7-day sparkline
    final sparkline = <double>[];
    double p = basePrice * 0.95;
    for (int i = 0; i < 6; i++) {
      p += p * ((rng.nextDouble() * 0.04) - 0.018);
      sparkline.add(double.parse(p.toStringAsFixed(2)));
    }
    sparkline.add(double.parse(currentPrice.toStringAsFixed(2)));

    final high24h = currentPrice * (1.0 + (rng.nextDouble() * 0.02 + 0.005));
    final low24h = currentPrice * (1.0 - (rng.nextDouble() * 0.02 + 0.005));

    return AssetPriceQuote(
      symbol: symbol,
      name: name,
      assetType: assetType,
      currentPrice: double.parse(currentPrice.toStringAsFixed(2)),
      change24hPct: double.parse(change24hPct.toStringAsFixed(2)),
      change24hAmount: double.parse(change24hAmount.toStringAsFixed(2)),
      high24h: double.parse(high24h.toStringAsFixed(2)),
      low24h: double.parse(low24h.toStringAsFixed(2)),
      currency: currency,
      sparkline: sparkline,
      lastUpdated: now,
    );
  }

  /// Calculate aggregate portfolio valuation metrics and asset allocation distribution.
  PortfolioSummary calculateSummary(
    List<InvestmentHolding> holdings,
    Map<String, AssetPriceQuote> quotes, {
    double usdToIdrRate = defaultUsdToIdrRate,
  }) {
    if (holdings.isEmpty) {
      return const PortfolioSummary(
        totalValueIdr: 0.0,
        totalInvestedIdr: 0.0,
        totalUnrealizedPnLIdr: 0.0,
        totalReturnPct: 0.0,
        dailyChangeIdr: 0.0,
        dailyChangePct: 0.0,
        allocationByType: {},
        allocationPctByType: {},
        holdingsCount: 0,
      );
    }

    double totalValueIdr = 0.0;
    double totalInvestedIdr = 0.0;
    double dailyChangeIdr = 0.0;

    final allocationByType = <AssetType, double>{
      AssetType.stock: 0.0,
      AssetType.crypto: 0.0,
      AssetType.mutualFund: 0.0,
      AssetType.goldCommodity: 0.0,
    };

    InvestmentHolding? topGainer;
    InvestmentHolding? topLoser;
    double topGainerPct = -999999.0;
    double topLoserPct = 999999.0;

    for (final holding in holdings) {
      final quote = quotes[holding.symbol] ?? _generateQuoteForSymbol(holding.symbol);
      final rate = holding.currency == 'USD' ? usdToIdrRate : 1.0;

      final investedValIdr = holding.totalInvested * rate;
      final currentValIdr = holding.currentValue(quote.currentPrice) * rate;
      final dailyDeltaIdr = (holding.sharesQuantity * quote.change24hAmount) * rate;

      totalValueIdr += currentValIdr;
      totalInvestedIdr += investedValIdr;
      dailyChangeIdr += dailyDeltaIdr;

      allocationByType[holding.assetType] =
          (allocationByType[holding.assetType] ?? 0.0) + currentValIdr;

      final pnlPct = holding.unrealizedPnLPct(quote.currentPrice);
      if (pnlPct > topGainerPct) {
        topGainerPct = pnlPct;
        topGainer = holding;
      }
      if (pnlPct < topLoserPct) {
        topLoserPct = pnlPct;
        topLoser = holding;
      }
    }

    final totalUnrealizedPnLIdr = totalValueIdr - totalInvestedIdr;
    final totalReturnPct = totalInvestedIdr > 0
        ? (totalUnrealizedPnLIdr / totalInvestedIdr) * 100.0
        : 0.0;
    final dailyChangePct = totalValueIdr > 0
        ? (dailyChangeIdr / totalValueIdr) * 100.0
        : 0.0;

    // Calculate percentages for allocation
    final allocationPctByType = <AssetType, double>{};
    for (final entry in allocationByType.entries) {
      allocationPctByType[entry.key] = totalValueIdr > 0
          ? (entry.value / totalValueIdr) * 100.0
          : 0.0;
    }

    return PortfolioSummary(
      totalValueIdr: totalValueIdr,
      totalInvestedIdr: totalInvestedIdr,
      totalUnrealizedPnLIdr: totalUnrealizedPnLIdr,
      totalReturnPct: totalReturnPct,
      dailyChangeIdr: dailyChangeIdr,
      dailyChangePct: dailyChangePct,
      allocationByType: allocationByType,
      allocationPctByType: allocationPctByType,
      holdingsCount: holdings.length,
      topGainer: topGainer,
      topLoser: topLoser,
      topGainerReturnPct: topGainerPct != -999999.0 ? topGainerPct : 0.0,
      topLoserReturnPct: topLoserPct != 999999.0 ? topLoserPct : 0.0,
    );
  }

  /// Checks watchlist items against current market prices and returns any triggered alerts.
  Future<List<WatchlistItem>> checkPriceAlerts(
    List<WatchlistItem> watchlist,
    Map<String, AssetPriceQuote> quotes,
  ) async {
    final triggeredList = <WatchlistItem>[];
    final db = await _dbHelper.database;

    for (final item in watchlist) {
      final quote = quotes[item.symbol] ?? _generateQuoteForSymbol(item.symbol);
      bool isTriggered = false;

      if (item.targetBuyPrice != null && quote.currentPrice <= item.targetBuyPrice!) {
        isTriggered = true;
      } else if (item.targetSellPrice != null && quote.currentPrice >= item.targetSellPrice!) {
        isTriggered = true;
      }

      if (isTriggered && !item.alertTriggered) {
        triggeredList.add(item);
        await db.update(
          'local_investment_watchlist',
          {'alert_triggered': 1},
          where: 'id = ?',
          whereArgs: [item.id],
        );
      }
    }

    return triggeredList;
  }

  /// Seed initial demo portfolio if user has no positions yet.
  Future<void> seedDemoDataIfEmpty({String userId = 'default_user'}) async {
    final existingHoldings = await getHoldings(userId: userId);
    if (existingHoldings.isNotEmpty) return;

    final now = DateTime.now();

    // 1. BBCA Bank Central Asia (500 shares = 5 lots @ Rp 9.800)
    final bbca = InvestmentHolding(
      id: 'demo_holding_bbca',
      userId: userId,
      symbol: 'BBCA',
      name: 'Bank Central Asia Tbk',
      assetType: AssetType.stock,
      sharesQuantity: 500,
      avgBuyPrice: 9800.0,
      currency: 'IDR',
      notes: 'Core long-term banking dividend portfolio',
      createdAt: now.subtract(const Duration(days: 45)),
      updatedAt: now.subtract(const Duration(days: 45)),
    );
    await saveHolding(bbca);

    // Initial buy lot for BBCA
    await _dbHelper.database.then((db) => db.insert(
          'local_investment_transactions',
          InvestmentLotTransaction(
            id: 'lot_bbca_initial',
            holdingId: bbca.id,
            userId: userId,
            type: LotTransactionType.buy,
            date: now.subtract(const Duration(days: 45)),
            quantity: 500,
            pricePerUnit: 9800.0,
            fee: 10000.0,
            notes: 'Initial accumulation order',
            createdAt: now.subtract(const Duration(days: 45)),
          ).toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        ));

    // 2. Bitcoin (0.025 BTC @ $64,200)
    final btc = InvestmentHolding(
      id: 'demo_holding_btc',
      userId: userId,
      symbol: 'BTC',
      name: 'Bitcoin',
      assetType: AssetType.crypto,
      sharesQuantity: 0.025,
      avgBuyPrice: 64200.0,
      currency: 'USD',
      notes: 'DCA digital gold reserve',
      createdAt: now.subtract(const Duration(days: 30)),
      updatedAt: now.subtract(const Duration(days: 30)),
    );
    await saveHolding(btc);

    await _dbHelper.database.then((db) => db.insert(
          'local_investment_transactions',
          InvestmentLotTransaction(
            id: 'lot_btc_initial',
            holdingId: btc.id,
            userId: userId,
            type: LotTransactionType.buy,
            date: now.subtract(const Duration(days: 30)),
            quantity: 0.025,
            pricePerUnit: 64200.0,
            fee: 5.0,
            notes: 'Cold storage hardware DCA',
            createdAt: now.subtract(const Duration(days: 30)),
          ).toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        ));

    // 3. Emas Antam (10 grams @ Rp 1.450.000 / gr)
    final gold = InvestmentHolding(
      id: 'demo_holding_gold',
      userId: userId,
      symbol: 'XAU',
      name: 'Emas Logam Mulia Antam (per gram)',
      assetType: AssetType.goldCommodity,
      sharesQuantity: 10,
      avgBuyPrice: 1450000.0,
      currency: 'IDR',
      notes: 'Inflation hedge emergency physical gold',
      createdAt: now.subtract(const Duration(days: 60)),
      updatedAt: now.subtract(const Duration(days: 60)),
    );
    await saveHolding(gold);

    // 4. Seed demo watchlists
    final existingWatchlist = await getWatchlist(userId: userId);
    if (existingWatchlist.isEmpty) {
      await addToWatchlist(WatchlistItem(
        id: 'watch_bbri',
        userId: userId,
        symbol: 'BBRI',
        name: 'Bank Rakyat Indonesia Tbk',
        assetType: AssetType.stock,
        targetBuyPrice: 4700.0,
        isPinned: true,
        currency: 'IDR',
        notes: 'Target buy on pullback below 4700',
        createdAt: now,
      ));

      await addToWatchlist(WatchlistItem(
        id: 'watch_nvda',
        userId: userId,
        symbol: 'NVDA',
        name: 'NVIDIA Corporation',
        assetType: AssetType.stock,
        targetBuyPrice: 130.0,
        targetSellPrice: 160.0,
        isPinned: true,
        currency: 'USD',
        notes: 'AI datacenter growth leader',
        createdAt: now,
      ));

      await addToWatchlist(WatchlistItem(
        id: 'watch_eth',
        userId: userId,
        symbol: 'ETH',
        name: 'Ethereum',
        assetType: AssetType.crypto,
        targetBuyPrice: 2500.0,
        isPinned: false,
        currency: 'USD',
        notes: 'Layer 1 smart contract platform',
        createdAt: now,
      ));

      await addToWatchlist(WatchlistItem(
        id: 'watch_sukuk',
        userId: userId,
        symbol: 'RDPT_SUKUK',
        name: 'Sucorinvest Sukuk Syariah',
        assetType: AssetType.mutualFund,
        targetBuyPrice: 1450.0,
        isPinned: false,
        currency: 'IDR',
        notes: 'Steady yield low volatility park envelope',
        createdAt: now,
      ));
    }
  }
}
