import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/investment_models.dart';

void main() {
  group('AssetType Enum Tests', () {
    test('fromString parses correctly with case insensitivity and aliases', () {
      expect(AssetType.fromString('stock'), equals(AssetType.stock));
      expect(AssetType.fromString('CRYPTO'), equals(AssetType.crypto));
      expect(AssetType.fromString('mutual_fund'), equals(AssetType.mutualFund));
      expect(AssetType.fromString('mutualfund'), equals(AssetType.mutualFund));
      expect(AssetType.fromString('gold'), equals(AssetType.goldCommodity));
      expect(AssetType.fromString('gold_commodity'), equals(AssetType.goldCommodity));
      expect(AssetType.fromString('unknown'), equals(AssetType.stock));
    });

    test('value and labels are non-empty and well-formed', () {
      for (final type in AssetType.values) {
        expect(type.value, isNotEmpty);
        expect(type.label, isNotEmpty);
        expect(type.shortLabel, isNotEmpty);
        expect(type.icon, isNotNull);
        expect(type.color, isNotNull);
      }
    });
  });

  group('InvestmentHolding Model Tests', () {
    final now = DateTime(2026, 10, 25);
    final holding = InvestmentHolding(
      id: 'h_1',
      userId: 'user_1',
      symbol: 'BBCA',
      name: 'Bank Central Asia Tbk',
      assetType: AssetType.stock,
      sharesQuantity: 500,
      avgBuyPrice: 9800.0,
      currency: 'IDR',
      createdAt: now,
      updatedAt: now,
    );

    test('Financial calculations evaluate correctly', () {
      // 500 * 9800 = 4,900,000
      expect(holding.totalInvested, equals(4900000.0));

      // At market price 10,000 -> Current Value = 5,000,000
      expect(holding.currentValue(10000.0), equals(5000000.0));

      // Unrealized PnL = 5,000,000 - 4,900,000 = +100,000
      expect(holding.unrealizedPnL(10000.0), equals(100000.0));

      // PnL % = (100,000 / 4,900,000) * 100 = ~2.0408%
      expect(holding.unrealizedPnLPct(10000.0), closeTo(2.0408, 0.001));

      // At loss price 9,000 -> Value = 4,500,000; PnL = -400,000
      expect(holding.unrealizedPnL(9000.0), equals(-400000.0));
      expect(holding.unrealizedPnLPct(9000.0), closeTo(-8.163, 0.001));
    });

    test('Serialization toMap and fromMap round-trips cleanly', () {
      final map = holding.toMap();
      final restored = InvestmentHolding.fromMap(map);

      expect(restored.id, equals(holding.id));
      expect(restored.symbol, equals(holding.symbol));
      expect(restored.assetType, equals(holding.assetType));
      expect(restored.sharesQuantity, equals(holding.sharesQuantity));
      expect(restored.avgBuyPrice, equals(holding.avgBuyPrice));
      expect(restored.currency, equals(holding.currency));
    });
  });

  group('InvestmentLotTransaction Model Tests', () {
    final now = DateTime(2026, 10, 25);

    test('Buy lot nominal incorporates fee', () {
      final buyLot = InvestmentLotTransaction(
        id: 'lot_1',
        holdingId: 'h_1',
        userId: 'user_1',
        type: LotTransactionType.buy,
        date: now,
        quantity: 100,
        pricePerUnit: 10000.0,
        fee: 5000.0,
        createdAt: now,
      );

      // (100 * 10000) + 5000 = 1,005,000
      expect(buyLot.totalNominal, equals(1005000.0));
    });

    test('Sell lot nominal deducts fee', () {
      final sellLot = InvestmentLotTransaction(
        id: 'lot_2',
        holdingId: 'h_1',
        userId: 'user_1',
        type: LotTransactionType.sell,
        date: now,
        quantity: 50,
        pricePerUnit: 11000.0,
        fee: 3000.0,
        createdAt: now,
      );

      // (50 * 11000) - 3000 = 550,000 - 3000 = 547,000
      expect(sellLot.totalNominal, equals(547000.0));
    });
  });

  group('WatchlistItem Model Tests', () {
    test('Serialization and properties round-trip correctly', () {
      final now = DateTime(2026, 10, 25);
      final item = WatchlistItem(
        id: 'w_1',
        userId: 'user_1',
        symbol: 'NVDA',
        name: 'NVIDIA Corp',
        assetType: AssetType.stock,
        targetBuyPrice: 125.0,
        targetSellPrice: 155.0,
        isPinned: true,
        alertTriggered: false,
        notes: 'AI Chip leader',
        currency: 'USD',
        createdAt: now,
      );

      final map = item.toMap();
      final restored = WatchlistItem.fromMap(map);

      expect(restored.id, equals(item.id));
      expect(restored.symbol, equals(item.symbol));
      expect(restored.targetBuyPrice, equals(125.0));
      expect(restored.targetSellPrice, equals(155.0));
      expect(restored.isPinned, isTrue);
      expect(restored.alertTriggered, isFalse);
    });
  });

  group('PortfolioSummary Model Tests', () {
    test('Calculates profitability and concentration flags accurately', () {
      final summary = PortfolioSummary(
        totalValueIdr: 10000000,
        totalInvestedIdr: 9000000,
        totalUnrealizedPnLIdr: 1000000,
        totalReturnPct: 11.11,
        dailyChangeIdr: 150000,
        dailyChangePct: 1.5,
        allocationByType: {
          AssetType.stock: 6000000,
          AssetType.crypto: 4000000,
        },
        allocationPctByType: {
          AssetType.stock: 60.0,
          AssetType.crypto: 40.0,
        },
        holdingsCount: 2,
      );

      expect(summary.isProfitable, isTrue);
      expect(summary.isDailyPositive, isTrue);
      expect(summary.hasHighConcentrationRisk, isTrue); // Stock is 60% > 50%
    });
  });
}
