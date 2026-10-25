import 'package:flutter/material.dart';

/// Supported asset classes in Peggy's investment portfolio tracker.
enum AssetType {
  stock,
  crypto,
  mutualFund,
  goldCommodity;

  String get value {
    switch (this) {
      case AssetType.stock:
        return 'stock';
      case AssetType.crypto:
        return 'crypto';
      case AssetType.mutualFund:
        return 'mutual_fund';
      case AssetType.goldCommodity:
        return 'gold_commodity';
    }
  }

  static AssetType fromString(String? val) {
    switch (val?.toLowerCase()) {
      case 'stock':
        return AssetType.stock;
      case 'crypto':
        return AssetType.crypto;
      case 'mutual_fund':
      case 'mutualfund':
        return AssetType.mutualFund;
      case 'gold_commodity':
      case 'gold':
      case 'commodity':
        return AssetType.goldCommodity;
      default:
        return AssetType.stock;
    }
  }

  String get label {
    switch (this) {
      case AssetType.stock:
        return 'Stocks & Equities';
      case AssetType.crypto:
        return 'Crypto & Digital';
      case AssetType.mutualFund:
        return 'Mutual Funds (Reksadana)';
      case AssetType.goldCommodity:
        return 'Gold & Commodities';
    }
  }

  String get shortLabel {
    switch (this) {
      case AssetType.stock:
        return 'Stock';
      case AssetType.crypto:
        return 'Crypto';
      case AssetType.mutualFund:
        return 'Funds';
      case AssetType.goldCommodity:
        return 'Gold';
    }
  }

  IconData get icon {
    switch (this) {
      case AssetType.stock:
        return Icons.show_chart_rounded;
      case AssetType.crypto:
        return Icons.currency_bitcoin_rounded;
      case AssetType.mutualFund:
        return Icons.account_balance_rounded;
      case AssetType.goldCommodity:
        return Icons.monetization_on_rounded;
    }
  }

  Color get color {
    switch (this) {
      case AssetType.stock:
        return const Color(0xFF3B82F6); // Blue
      case AssetType.crypto:
        return const Color(0xFFF59E0B); // Amber / Orange
      case AssetType.mutualFund:
        return const Color(0xFF10B981); // Emerald
      case AssetType.goldCommodity:
        return const Color(0xFFEAB308); // Gold Yellow
    }
  }
}

/// Transaction type when logging lots for an asset holding.
enum LotTransactionType {
  buy,
  sell,
  dividend;

  String get value {
    switch (this) {
      case LotTransactionType.buy:
        return 'buy';
      case LotTransactionType.sell:
        return 'sell';
      case LotTransactionType.dividend:
        return 'dividend';
    }
  }

  static LotTransactionType fromString(String? val) {
    switch (val?.toLowerCase()) {
      case 'buy':
        return LotTransactionType.buy;
      case 'sell':
        return LotTransactionType.sell;
      case 'dividend':
        return LotTransactionType.dividend;
      default:
        return LotTransactionType.buy;
    }
  }

  String get label {
    switch (this) {
      case LotTransactionType.buy:
        return 'Buy';
      case LotTransactionType.sell:
        return 'Sell';
      case LotTransactionType.dividend:
        return 'Dividend / Yield';
    }
  }

  Color get color {
    switch (this) {
      case LotTransactionType.buy:
        return const Color(0xFF10B981);
      case LotTransactionType.sell:
        return const Color(0xFFEF4444);
      case LotTransactionType.dividend:
        return const Color(0xFF3B82F6);
    }
  }
}

/// Represents an asset position held by the user.
class InvestmentHolding {
  final String id;
  final String userId;
  final String symbol;
  final String name;
  final AssetType assetType;
  final double sharesQuantity;
  final double avgBuyPrice;
  final String currency; // 'IDR', 'USD'
  final int? pocketId;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const InvestmentHolding({
    required this.id,
    required this.userId,
    required this.symbol,
    required this.name,
    required this.assetType,
    required this.sharesQuantity,
    required this.avgBuyPrice,
    this.currency = 'IDR',
    this.pocketId,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Total capital invested based on weighted average cost basis.
  double get totalInvested => sharesQuantity * avgBuyPrice;

  /// Current valuation given an active market quote price.
  double currentValue(double currentPrice) => sharesQuantity * currentPrice;

  /// Nominal unrealized profit/loss in holding currency.
  double unrealizedPnL(double currentPrice) => currentValue(currentPrice) - totalInvested;

  /// Percentage return on invested capital.
  double unrealizedPnLPct(double currentPrice) {
    if (totalInvested <= 0) return 0.0;
    return (unrealizedPnL(currentPrice) / totalInvested) * 100.0;
  }

  InvestmentHolding copyWith({
    String? id,
    String? userId,
    String? symbol,
    String? name,
    AssetType? assetType,
    double? sharesQuantity,
    double? avgBuyPrice,
    String? currency,
    int? pocketId,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return InvestmentHolding(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      symbol: symbol ?? this.symbol,
      name: name ?? this.name,
      assetType: assetType ?? this.assetType,
      sharesQuantity: sharesQuantity ?? this.sharesQuantity,
      avgBuyPrice: avgBuyPrice ?? this.avgBuyPrice,
      currency: currency ?? this.currency,
      pocketId: pocketId ?? this.pocketId,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'symbol': symbol,
      'name': name,
      'asset_type': assetType.value,
      'shares_quantity': sharesQuantity,
      'avg_buy_price': avgBuyPrice,
      'currency': currency,
      'pocket_id': pocketId,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory InvestmentHolding.fromMap(Map<String, dynamic> map) {
    return InvestmentHolding(
      id: map['id'] as String,
      userId: map['user_id'] as String? ?? 'default_user',
      symbol: map['symbol'] as String,
      name: map['name'] as String,
      assetType: AssetType.fromString(map['asset_type'] as String?),
      sharesQuantity: (map['shares_quantity'] as num).toDouble(),
      avgBuyPrice: (map['avg_buy_price'] as num).toDouble(),
      currency: map['currency'] as String? ?? 'IDR',
      pocketId: map['pocket_id'] as int?,
      notes: map['notes'] as String?,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

/// An individual buy/sell transaction lot against a holding.
class InvestmentLotTransaction {
  final String id;
  final String holdingId;
  final String userId;
  final LotTransactionType type;
  final DateTime date;
  final double quantity;
  final double pricePerUnit;
  final double fee;
  final String? notes;
  final DateTime createdAt;

  const InvestmentLotTransaction({
    required this.id,
    required this.holdingId,
    required this.userId,
    required this.type,
    required this.date,
    required this.quantity,
    required this.pricePerUnit,
    this.fee = 0.0,
    this.notes,
    required this.createdAt,
  });

  /// Total outlay or proceeds including fees.
  double get totalNominal {
    if (type == LotTransactionType.buy) {
      return (quantity * pricePerUnit) + fee;
    } else {
      return (quantity * pricePerUnit) - fee;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'holding_id': holdingId,
      'user_id': userId,
      'type': type.value,
      'date': date.toIso8601String(),
      'quantity': quantity,
      'price_per_unit': pricePerUnit,
      'fee': fee,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory InvestmentLotTransaction.fromMap(Map<String, dynamic> map) {
    return InvestmentLotTransaction(
      id: map['id'] as String,
      holdingId: map['holding_id'] as String,
      userId: map['user_id'] as String? ?? 'default_user',
      type: LotTransactionType.fromString(map['type'] as String?),
      date: DateTime.tryParse(map['date'] as String? ?? '') ?? DateTime.now(),
      quantity: (map['quantity'] as num).toDouble(),
      pricePerUnit: (map['price_per_unit'] as num).toDouble(),
      fee: (map['fee'] as num?)?.toDouble() ?? 0.0,
      notes: map['notes'] as String?,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

/// Represents an asset tracked in the user's Watchlist with optional price alert targets.
class WatchlistItem {
  final String id;
  final String userId;
  final String symbol;
  final String name;
  final AssetType assetType;
  final double? targetBuyPrice;
  final double? targetSellPrice;
  final bool isPinned;
  final bool alertTriggered;
  final String? notes;
  final String currency;
  final DateTime createdAt;

  const WatchlistItem({
    required this.id,
    required this.userId,
    required this.symbol,
    required this.name,
    required this.assetType,
    this.targetBuyPrice,
    this.targetSellPrice,
    this.isPinned = false,
    this.alertTriggered = false,
    this.notes,
    this.currency = 'IDR',
    required this.createdAt,
  });

  WatchlistItem copyWith({
    String? id,
    String? userId,
    String? symbol,
    String? name,
    AssetType? assetType,
    double? targetBuyPrice,
    double? targetSellPrice,
    bool? isPinned,
    bool? alertTriggered,
    String? notes,
    String? currency,
    DateTime? createdAt,
  }) {
    return WatchlistItem(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      symbol: symbol ?? this.symbol,
      name: name ?? this.name,
      assetType: assetType ?? this.assetType,
      targetBuyPrice: targetBuyPrice ?? this.targetBuyPrice,
      targetSellPrice: targetSellPrice ?? this.targetSellPrice,
      isPinned: isPinned ?? this.isPinned,
      alertTriggered: alertTriggered ?? this.alertTriggered,
      notes: notes ?? this.notes,
      currency: currency ?? this.currency,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'symbol': symbol,
      'name': name,
      'asset_type': assetType.value,
      'target_buy_price': targetBuyPrice,
      'target_sell_price': targetSellPrice,
      'is_pinned': isPinned ? 1 : 0,
      'alert_triggered': alertTriggered ? 1 : 0,
      'notes': notes,
      'currency': currency,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory WatchlistItem.fromMap(Map<String, dynamic> map) {
    return WatchlistItem(
      id: map['id'] as String,
      userId: map['user_id'] as String? ?? 'default_user',
      symbol: map['symbol'] as String,
      name: map['name'] as String,
      assetType: AssetType.fromString(map['asset_type'] as String?),
      targetBuyPrice: (map['target_buy_price'] as num?)?.toDouble(),
      targetSellPrice: (map['target_sell_price'] as num?)?.toDouble(),
      isPinned: (map['is_pinned'] as int? ?? 0) == 1,
      alertTriggered: (map['alert_triggered'] as int? ?? 0) == 1,
      notes: map['notes'] as String?,
      currency: map['currency'] as String? ?? 'IDR',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

/// Real-time or cached market price quote for an asset.
class AssetPriceQuote {
  final String symbol;
  final String name;
  final AssetType assetType;
  final double currentPrice;
  final double change24hPct;
  final double change24hAmount;
  final double high24h;
  final double low24h;
  final String currency; // 'IDR' or 'USD'
  final List<double> sparkline; // 7 historical daily price points
  final DateTime lastUpdated;

  const AssetPriceQuote({
    required this.symbol,
    required this.name,
    required this.assetType,
    required this.currentPrice,
    required this.change24hPct,
    required this.change24hAmount,
    required this.high24h,
    required this.low24h,
    required this.currency,
    required this.sparkline,
    required this.lastUpdated,
  });

  bool get isPositiveChange => change24hPct >= 0;
}

/// Aggregated portfolio valuation metrics and asset allocation distribution.
class PortfolioSummary {
  final double totalValueIdr;
  final double totalInvestedIdr;
  final double totalUnrealizedPnLIdr;
  final double totalReturnPct;
  final double dailyChangeIdr;
  final double dailyChangePct;
  final Map<AssetType, double> allocationByType;
  final Map<AssetType, double> allocationPctByType;
  final int holdingsCount;
  final InvestmentHolding? topGainer;
  final InvestmentHolding? topLoser;
  final double topGainerReturnPct;
  final double topLoserReturnPct;

  const PortfolioSummary({
    required this.totalValueIdr,
    required this.totalInvestedIdr,
    required this.totalUnrealizedPnLIdr,
    required this.totalReturnPct,
    required this.dailyChangeIdr,
    required this.dailyChangePct,
    required this.allocationByType,
    required this.allocationPctByType,
    required this.holdingsCount,
    this.topGainer,
    this.topLoser,
    this.topGainerReturnPct = 0.0,
    this.topLoserReturnPct = 0.0,
  });

  bool get isProfitable => totalUnrealizedPnLIdr >= 0;
  bool get isDailyPositive => dailyChangeIdr >= 0;

  /// Check if any single asset class constitutes > 50% of the entire portfolio.
  bool get hasHighConcentrationRisk {
    for (final pct in allocationPctByType.values) {
      if (pct > 50.0) return true;
    }
    return false;
  }
}

/// Catalog item representing a known stock, crypto, or fund asset available for fast addition.
class AssetCatalogItem {
  final String symbol;
  final String name;
  final AssetType assetType;
  final String currency;
  final double defaultPrice;
  final String exchangeOrPlatform;

  const AssetCatalogItem({
    required this.symbol,
    required this.name,
    required this.assetType,
    required this.currency,
    required this.defaultPrice,
    required this.exchangeOrPlatform,
  });
}
