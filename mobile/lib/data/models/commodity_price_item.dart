import 'package:peggy/domain/services/peep_shield_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Categories of tracked daily commodities
enum CommodityCategory {
  fuel,
  lpgGas,
  stapleFood,
  utilities;

  String get displayName {
    switch (this) {
      case CommodityCategory.fuel:
        return 'Fuel (BBM)';
      case CommodityCategory.lpgGas:
        return 'Gas (LPG)';
      case CommodityCategory.stapleFood:
        return 'Sembako & Staples';
      case CommodityCategory.utilities:
        return 'Utilities';
    }
  }

  IconData get icon {
    switch (this) {
      case CommodityCategory.fuel:
        return Icons.local_gas_station_rounded;
      case CommodityCategory.lpgGas:
        return Icons.propane_tank_rounded;
      case CommodityCategory.stapleFood:
        return Icons.shopping_basket_rounded;
      case CommodityCategory.utilities:
        return Icons.bolt_rounded;
    }
  }

  Color get color {
    switch (this) {
      case CommodityCategory.fuel:
        return Colors.orangeAccent;
      case CommodityCategory.lpgGas:
        return Colors.purpleAccent;
      case CommodityCategory.stapleFood:
        return Colors.tealAccent;
      case CommodityCategory.utilities:
        return Colors.blueAccent;
    }
  }

  static CommodityCategory fromString(String val) {
    switch (val.toLowerCase()) {
      case 'fuel':
        return CommodityCategory.fuel;
      case 'lpggas':
      case 'lpg_gas':
      case 'gas':
        return CommodityCategory.lpgGas;
      case 'staplefood':
      case 'staple_food':
      case 'sembako':
        return CommodityCategory.stapleFood;
      default:
        return CommodityCategory.utilities;
    }
  }
}

/// Country descriptor for multi-country selection
class CommodityCountry {
  final String code; // 'ID', 'US', 'GB', 'JP'
  final String name;
  final String flag;
  final String currencyCode;
  final String currencySymbol;
  final List<String> regions;

  const CommodityCountry({
    required this.code,
    required this.name,
    required this.flag,
    required this.currencyCode,
    required this.currencySymbol,
    required this.regions,
  });

  static const List<CommodityCountry> supportedCountries = [
    CommodityCountry(
      code: 'ID',
      name: 'Indonesia',
      flag: '🇮🇩',
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      regions: [
        'All Regions',
        'DKI Jakarta',
        'Jawa Barat',
        'Jawa Tengah',
        'DI Yogyakarta',
        'Jawa Timur',
        'Banten',
        'Bali',
        'Sumatera Utara',
        'Sumatera Barat',
        'Riau',
        'Kepulauan Riau',
        'Sumatera Selatan',
        'Lampung',
        'Kalimantan Barat',
        'Kalimantan Timur',
        'Kalimantan Selatan',
        'Sulawesi Selatan',
        'Sulawesi Utara',
        'Papua',
        'FTZ Batam',
        'FTZ Sabang',
      ],
    ),
    CommodityCountry(
      code: 'US',
      name: 'United States',
      flag: '🇺🇸',
      currencyCode: 'USD',
      currencySymbol: '\$',
      regions: [
        'All Regions',
        'California',
        'Texas',
        'New York',
        'Florida',
        'Illinois',
        'Washington',
      ],
    ),
    CommodityCountry(
      code: 'GB',
      name: 'United Kingdom',
      flag: '🇬🇧',
      currencyCode: 'GBP',
      currencySymbol: '£',
      regions: [
        'All Regions',
        'Greater London',
        'South East',
        'Midlands',
        'North West',
        'Scotland',
      ],
    ),
    CommodityCountry(
      code: 'JP',
      name: 'Japan',
      flag: '🇯🇵',
      currencyCode: 'JPY',
      currencySymbol: '¥',
      regions: [
        'All Regions',
        'Tokyo',
        'Osaka',
        'Kanagawa',
        'Aichi',
        'Hokkaido',
        'Fukuoka',
      ],
    ),
  ];

  static CommodityCountry findByCode(String code) {
    return supportedCountries.firstWhere(
      (c) => c.code.toUpperCase() == code.toUpperCase(),
      orElse: () => supportedCountries.first,
    );
  }
}

/// Represents a single tracked commodity price item
class CommodityPriceItem {
  final String id;
  final String name;
  final CommodityCategory category;
  final String countryCode;
  final String regionCode;
  final String regionName;
  final double price;
  final double? previousPrice;
  final String currencyCode;
  final String currencySymbol;
  final String unit; // 'L', 'gal', 'kg', '5.5kg cyl', '12kg cyl'
  final double priceChangePercent;
  final bool isSubsidized;
  final String sourceProvider;
  final bool isFallback;
  final DateTime effectiveDate;
  final bool isBookmarked;
  final double? normalizedPricePerLiter;

  const CommodityPriceItem({
    required this.id,
    required this.name,
    required this.category,
    required this.countryCode,
    required this.regionCode,
    required this.regionName,
    required this.price,
    this.previousPrice,
    required this.currencyCode,
    required this.currencySymbol,
    required this.unit,
    this.priceChangePercent = 0.0,
    this.isSubsidized = false,
    required this.sourceProvider,
    this.isFallback = false,
    required this.effectiveDate,
    this.isBookmarked = false,
    this.normalizedPricePerLiter,
  });

  /// True if price increased since previous observation
  bool get isIncrease => priceChangePercent > 0.05;

  /// True if price decreased since previous observation
  bool get isDecrease => priceChangePercent < -0.05;

  /// Formatted price with currency symbol
  String get formattedPrice {
    final formatter = NumberFormat('#,###.##');
    if (currencyCode == 'IDR') {
      return '$currencySymbol ${PeepMask.fmt(NumberFormat('#,###'), price)}';
    }
    return '$currencySymbol ${formatter.format(price)}';
  }

  /// Change string with percentage and direction
  String get changeFormatted {
    if (priceChangePercent == 0.0) return '0.0%';
    final sign = priceChangePercent > 0 ? '+' : '';
    return '$sign${priceChangePercent.toStringAsFixed(1)}%';
  }

  /// Trend badge color
  Color get trendColor {
    if (isIncrease) return Colors.redAccent;
    if (isDecrease) return Colors.greenAccent;
    return Colors.white54;
  }

  /// Trend icon
  IconData get trendIcon {
    if (isIncrease) return Icons.trending_up_rounded;
    if (isDecrease) return Icons.trending_down_rounded;
    return Icons.trending_flat_rounded;
  }

  CommodityPriceItem copyWith({
    String? id,
    String? name,
    CommodityCategory? category,
    String? countryCode,
    String? regionCode,
    String? regionName,
    double? price,
    double? previousPrice,
    String? currencyCode,
    String? currencySymbol,
    String? unit,
    double? priceChangePercent,
    bool? isSubsidized,
    String? sourceProvider,
    bool? isFallback,
    DateTime? effectiveDate,
    bool? isBookmarked,
    double? normalizedPricePerLiter,
  }) {
    return CommodityPriceItem(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      countryCode: countryCode ?? this.countryCode,
      regionCode: regionCode ?? this.regionCode,
      regionName: regionName ?? this.regionName,
      price: price ?? this.price,
      previousPrice: previousPrice ?? this.previousPrice,
      currencyCode: currencyCode ?? this.currencyCode,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      unit: unit ?? this.unit,
      priceChangePercent: priceChangePercent ?? this.priceChangePercent,
      isSubsidized: isSubsidized ?? this.isSubsidized,
      sourceProvider: sourceProvider ?? this.sourceProvider,
      isFallback: isFallback ?? this.isFallback,
      effectiveDate: effectiveDate ?? this.effectiveDate,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      normalizedPricePerLiter: normalizedPricePerLiter ?? this.normalizedPricePerLiter,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category.name,
      'countryCode': countryCode,
      'regionCode': regionCode,
      'regionName': regionName,
      'price': price,
      'previousPrice': previousPrice,
      'currencyCode': currencyCode,
      'currencySymbol': currencySymbol,
      'unit': unit,
      'priceChangePercent': priceChangePercent,
      'isSubsidized': isSubsidized,
      'sourceProvider': sourceProvider,
      'isFallback': isFallback,
      'effectiveDate': effectiveDate.toIso8601String(),
      'isBookmarked': isBookmarked,
      'normalizedPricePerLiter': normalizedPricePerLiter,
    };
  }

  factory CommodityPriceItem.fromJson(Map<String, dynamic> json) {
    return CommodityPriceItem(
      id: json['id'] as String,
      name: json['name'] as String,
      category: CommodityCategory.fromString(json['category'] as String? ?? 'fuel'),
      countryCode: json['countryCode'] as String? ?? 'ID',
      regionCode: json['regionCode'] as String? ?? 'ID-JK',
      regionName: json['regionName'] as String? ?? 'DKI Jakarta',
      price: (json['price'] as num).toDouble(),
      previousPrice: (json['previousPrice'] as num?)?.toDouble(),
      currencyCode: json['currencyCode'] as String? ?? 'IDR',
      currencySymbol: json['currencySymbol'] as String? ?? 'Rp',
      unit: json['unit'] as String? ?? 'L',
      priceChangePercent: (json['priceChangePercent'] as num?)?.toDouble() ?? 0.0,
      isSubsidized: json['isSubsidized'] as bool? ?? false,
      sourceProvider: json['sourceProvider'] as String? ?? 'Unknown',
      isFallback: json['isFallback'] as bool? ?? false,
      effectiveDate: json['effectiveDate'] != null
          ? DateTime.parse(json['effectiveDate'] as String)
          : DateTime.now(),
      isBookmarked: json['isBookmarked'] as bool? ?? false,
      normalizedPricePerLiter: (json['normalizedPricePerLiter'] as num?)?.toDouble(),
    );
  }
}

/// Comparison result between two regions for the same item
class RegionPriceComparison {
  final String itemName;
  final String categoryName;
  final String unit;
  final String regionA;
  final double priceA;
  final String regionB;
  final double priceB;
  final String currencySymbol;

  const RegionPriceComparison({
    required this.itemName,
    required this.categoryName,
    required this.unit,
    required this.regionA,
    required this.priceA,
    required this.regionB,
    required this.priceB,
    required this.currencySymbol,
  });

  double get priceDiff => (priceB - priceA).abs();
  double get percentDiff => priceA == 0 ? 0 : ((priceB - priceA) / priceA) * 100;
  bool get isIdentical => (priceA - priceB).abs() < 0.001;
  String get cheaperRegion => priceA <= priceB ? regionA : regionB;
}

/// Represents a historical price observation point for trend charting
class CommodityPriceHistoryPoint {
  final DateTime date;
  final double price;
  final double changePercent;

  const CommodityPriceHistoryPoint({
    required this.date,
    required this.price,
    this.changePercent = 0.0,
  });

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'price': price,
        'changePercent': changePercent,
      };

  factory CommodityPriceHistoryPoint.fromJson(Map<String, dynamic> json) =>
      CommodityPriceHistoryPoint(
        date: DateTime.parse(json['date'] as String),
        price: (json['price'] as num).toDouble(),
        changePercent: (json['changePercent'] as num?)?.toDouble() ?? 0.0,
      );
}
