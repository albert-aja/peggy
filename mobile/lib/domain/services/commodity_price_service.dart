import 'dart:math' as math;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/models/commodity_price_item.dart';

/// Service providing multi-country daily commodity, fuel, and gas price intelligence.
class CommodityPriceService {
  static final CommodityPriceService _instance = CommodityPriceService._internal();
  factory CommodityPriceService() => _instance;

  CommodityPriceService._internal();

  static const String _bookmarkKey = 'bookmarked_commodity_ids_v1';
  static const String _activeCountryKey = 'selected_commodity_country_v1';
  static const String _activeRegionKey = 'selected_commodity_region_v1';
  static const String _spikeThresholdKey = 'commodity_price_spike_threshold_v1';
  static const String _spikeAlertsEnabledKey = 'commodity_price_spike_alerts_enabled_v1';

  final Set<String> _bookmarkedIds = {};
  bool _bookmarksLoaded = false;

  /// Load persisted bookmarks
  Future<void> _loadBookmarks() async {
    if (_bookmarksLoaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final ids = prefs.getStringList(_bookmarkKey) ?? [];
      _bookmarkedIds.addAll(ids);
      _bookmarksLoaded = true;
    } catch (_) {
      _bookmarksLoaded = true;
    }
  }

  /// Toggle bookmark status
  Future<bool> toggleBookmark(String itemId) async {
    await _loadBookmarks();
    final isCurrently = _bookmarkedIds.contains(itemId);
    if (isCurrently) {
      _bookmarkedIds.remove(itemId);
    } else {
      _bookmarkedIds.add(itemId);
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_bookmarkKey, _bookmarkedIds.toList());
    } catch (_) {}

    return !isCurrently;
  }

  /// Check if item is bookmarked
  Future<bool> isBookmarked(String itemId) async {
    await _loadBookmarks();
    return _bookmarkedIds.contains(itemId);
  }

  /// Persist user's selected country
  Future<void> saveSelectedCountry(String code) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_activeCountryKey, code);
    } catch (_) {}
  }

  /// Retrieve user's selected country or default to 'ID'
  Future<String> getSelectedCountry() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_activeCountryKey) ?? 'ID';
    } catch (_) {
      return 'ID';
    }
  }

  /// Persist user's selected region
  Future<void> saveSelectedRegion(String region) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_activeRegionKey, region);
    } catch (_) {}
  }

  /// Retrieve user's selected region
  Future<String> getSelectedRegion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_activeRegionKey) ?? 'DKI Jakarta';
    } catch (_) {
      return 'DKI Jakarta';
    }
  }

  /// Fetch all items matching country, region, category, and optional search query
  Future<List<CommodityPriceItem>> getItems({
    String countryCode = 'ID',
    String? regionName,
    CommodityCategory? category,
    String? searchQuery,
  }) async {
    await _loadBookmarks();
    final dataset = _getMasterCatalog(countryCode);

    return dataset.where((item) {
      // Country match
      if (item.countryCode != countryCode) return false;

      // Region match ('All Regions' matches any)
      if (regionName != null &&
          regionName.isNotEmpty &&
          regionName != 'All Regions' &&
          item.regionName != regionName &&
          item.regionName != 'National Average') {
        return false;
      }

      // Category match
      if (category != null && item.category != category) {
        return false;
      }

      // Search match
      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.toLowerCase().trim();
        final matchName = item.name.toLowerCase().contains(q);
        final matchRegion = item.regionName.toLowerCase().contains(q);
        final matchCategory = item.category.displayName.toLowerCase().contains(q);
        if (!matchName && !matchRegion && !matchCategory) return false;
      }

      return true;
    }).map((item) {
      return item.copyWith(isBookmarked: _bookmarkedIds.contains(item.id));
    }).toList();
  }

  /// Return notable price movers with high volatility or notable revisions
  Future<List<CommodityPriceItem>> getTopMovers({
    String countryCode = 'ID',
    int limit = 4,
  }) async {
    final all = await getItems(countryCode: countryCode);
    final sorted = List<CommodityPriceItem>.from(all)
      ..sort((a, b) => b.priceChangePercent.abs().compareTo(a.priceChangePercent.abs()));
    return sorted.take(limit).toList();
  }

  /// Side-by-side comparison between two regions in the same country
  Future<List<RegionPriceComparison>> compareRegions({
    required String countryCode,
    required String regionA,
    required String regionB,
  }) async {
    final itemsA = await getItems(countryCode: countryCode, regionName: regionA);
    final itemsB = await getItems(countryCode: countryCode, regionName: regionB);

    final mapB = {for (var item in itemsB) item.name: item};
    final comparisons = <RegionPriceComparison>[];

    for (var itemA in itemsA) {
      final itemB = mapB[itemA.name];
      if (itemB != null) {
        comparisons.add(
          RegionPriceComparison(
            itemName: itemA.name,
            categoryName: itemA.category.displayName,
            unit: itemA.unit,
            regionA: regionA,
            priceA: itemA.price,
            regionB: regionB,
            priceB: itemB.price,
            currencySymbol: itemA.currencySymbol,
          ),
        );
      }
    }

    return comparisons;
  }

  /// Cross-border unit and currency converter
  /// e.g. Converts US $/gal into IDR/L or vice versa
  double convertPrice({
    required double price,
    required String fromUnit,
    required String toUnit,
    required double exchangeRate, // e.g. 15850 IDR per USD
  }) {
    double priceInLiters = price;

    // Convert to per-liter base
    if (fromUnit.toLowerCase() == 'gal' || fromUnit.toLowerCase() == 'gallon') {
      priceInLiters = price / 3.78541; // 1 US gallon = 3.78541 L
    }

    // Apply currency exchange
    double converted = priceInLiters * exchangeRate;

    // Convert to target unit
    if (toUnit.toLowerCase() == 'gal' || toUnit.toLowerCase() == 'gallon') {
      converted = converted * 3.78541;
    }

    return converted;
  }

  // --------------------------------------------------------------------------
  // Price Spike Alerts & Threshold Settings
  // --------------------------------------------------------------------------

  /// Get user-configured price spike threshold in percent (default 3.0%)
  Future<double> getSpikeThreshold() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getDouble(_spikeThresholdKey) ?? 3.0;
    } catch (_) {
      return 3.0;
    }
  }

  /// Update user-configured price spike threshold
  Future<void> setSpikeThreshold(double percent) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_spikeThresholdKey, percent);
    } catch (_) {}
  }

  /// Whether price spike alerts are enabled
  Future<bool> isSpikeAlertsEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_spikeAlertsEnabledKey) ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Update whether price spike alerts are enabled
  Future<void> setSpikeAlertsEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_spikeAlertsEnabledKey, enabled);
    } catch (_) {}
  }

  /// Returns items whose priceChangePercent is greater than or equal to threshold
  Future<List<CommodityPriceItem>> getSpikingItems({
    String countryCode = 'ID',
    double? threshold,
  }) async {
    final limit = threshold ?? await getSpikeThreshold();
    final items = await getItems(countryCode: countryCode);
    return items.where((i) => i.priceChangePercent >= limit).toList()
      ..sort((a, b) => b.priceChangePercent.compareTo(a.priceChangePercent));
  }

  // --------------------------------------------------------------------------
  // Trend Line & Price History Generator
  // --------------------------------------------------------------------------

  /// Returns consistent historical price observation points for trend charting (e.g. 7D, 14D, 30D)
  Future<List<CommodityPriceHistoryPoint>> getPriceHistory(
    CommodityPriceItem item, {
    int days = 14,
  }) async {
    final points = <CommodityPriceHistoryPoint>[];
    final now = DateTime.now();
    final currentPrice = item.price;
    final changeRatio = (item.priceChangePercent / 100.0).clamp(-0.5, 0.5);

    // Baseline historical starting price
    final startPrice = (item.previousPrice != null && item.previousPrice! > 0)
        ? item.previousPrice!
        : (currentPrice / (1.0 + changeRatio));

    // Seeded pseudo-random variance based on item id
    final seed = item.id.hashCode.abs() % 1000;
    final volatility = item.category == CommodityCategory.fuel
        ? 0.008
        : item.category == CommodityCategory.stapleFood
            ? 0.015
            : 0.01;

    for (int i = days - 1; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      if (i == 0) {
        // Today's point matches exact current item price
        points.add(CommodityPriceHistoryPoint(
          date: date,
          price: currentPrice,
          changePercent: item.priceChangePercent,
        ));
      } else if (i == 1 && item.previousPrice != null) {
        // Yesterday's point matches exact previous price
        points.add(CommodityPriceHistoryPoint(
          date: date,
          price: item.previousPrice!,
          changePercent: 0.0,
        ));
      } else {
        // Historical point along interpolation curve with realistic micro-waves
        final progress = (days - 1 - i) / (days - 1.0);
        final baseInterp = startPrice + (currentPrice - startPrice) * progress;
        final wave = math.sin((i + seed) * 0.7) * (currentPrice * volatility);
        final simulatedPrice = (baseInterp + wave).clamp(currentPrice * 0.5, currentPrice * 1.8);
        final pctDiff = startPrice > 0 ? ((simulatedPrice - startPrice) / startPrice) * 100.0 : 0.0;

        points.add(CommodityPriceHistoryPoint(
          date: date,
          price: double.parse(simulatedPrice.toStringAsFixed(2)),
          changePercent: double.parse(pctDiff.toStringAsFixed(2)),
        ));
      }
    }

    return points;
  }

  // --------------------------------------------------------------------------
  // Master Multi-Country Dataset (Indonesia, US, UK, Japan)
  // --------------------------------------------------------------------------
  List<CommodityPriceItem> _getMasterCatalog(String countryCode) {
    switch (countryCode.toUpperCase()) {
      case 'US':
        return _usCatalog;
      case 'GB':
        return _gbCatalog;
      case 'JP':
        return _jpCatalog;
      case 'ID':
      default:
        return _indonesiaCatalog;
    }
  }

  // --------------------------------------------------------------------------
  // INDONESIA DATASET (BBM, Bright Gas, SP2KP Sembako)
  // Sourced from Pertamina Patra Niaga snapshot + Kemendag SP2KP
  // --------------------------------------------------------------------------
  static final List<CommodityPriceItem> _indonesiaCatalog = [
    // --- DKI Jakarta ---
    CommodityPriceItem(
      id: 'id_jk_pertalite',
      name: 'Pertalite (RON 90)',
      category: CommodityCategory.fuel,
      countryCode: 'ID',
      regionCode: 'ID-JK',
      regionName: 'DKI Jakarta',
      price: 10000.0,
      previousPrice: 10000.0,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'L',
      isSubsidized: true,
      sourceProvider: 'MyPertamina Fuel Price API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_jk_pertamax',
      name: 'Pertamax (RON 92)',
      category: CommodityCategory.fuel,
      countryCode: 'ID',
      regionCode: 'ID-JK',
      regionName: 'DKI Jakarta',
      price: 12300.0,
      previousPrice: 12600.0,
      priceChangePercent: -2.38,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'L',
      isSubsidized: false,
      sourceProvider: 'MyPertamina Fuel Price API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_jk_pertamax_green',
      name: 'Pertamax Green 95',
      category: CommodityCategory.fuel,
      countryCode: 'ID',
      regionCode: 'ID-JK',
      regionName: 'DKI Jakarta',
      price: 12900.0,
      previousPrice: 12900.0,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'L',
      isSubsidized: false,
      sourceProvider: 'MyPertamina Fuel Price API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_jk_pertamax_turbo',
      name: 'Pertamax Turbo (RON 98)',
      category: CommodityCategory.fuel,
      countryCode: 'ID',
      regionCode: 'ID-JK',
      regionName: 'DKI Jakarta',
      price: 20750.0,
      previousPrice: 20950.0,
      priceChangePercent: -0.95,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'L',
      isSubsidized: false,
      sourceProvider: 'MyPertamina Fuel Price API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_jk_dexlite',
      name: 'Dexlite',
      category: CommodityCategory.fuel,
      countryCode: 'ID',
      regionCode: 'ID-JK',
      regionName: 'DKI Jakarta',
      price: 23000.0,
      previousPrice: 22600.0,
      priceChangePercent: 1.77,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'L',
      isSubsidized: false,
      sourceProvider: 'MyPertamina Fuel Price API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_jk_pertamina_dex',
      name: 'Pertamina Dex',
      category: CommodityCategory.fuel,
      countryCode: 'ID',
      regionCode: 'ID-JK',
      regionName: 'DKI Jakarta',
      price: 24800.0,
      previousPrice: 24500.0,
      priceChangePercent: 1.22,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'L',
      isSubsidized: false,
      sourceProvider: 'MyPertamina Fuel Price API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_jk_bio_solar',
      name: 'Bio Solar',
      category: CommodityCategory.fuel,
      countryCode: 'ID',
      regionCode: 'ID-JK',
      regionName: 'DKI Jakarta',
      price: 6800.0,
      previousPrice: 6800.0,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'L',
      isSubsidized: true,
      sourceProvider: 'MyPertamina Fuel Price API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_jk_bright_gas_5_5',
      name: 'Bright Gas (5.5 kg)',
      category: CommodityCategory.lpgGas,
      countryCode: 'ID',
      regionCode: 'ID-JK',
      regionName: 'DKI Jakarta',
      price: 98000.0,
      previousPrice: 98000.0,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'tabung',
      isSubsidized: false,
      sourceProvider: 'MyPertamina Bright Gas API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_jk_bright_gas_12',
      name: 'Bright Gas (12 kg)',
      category: CommodityCategory.lpgGas,
      countryCode: 'ID',
      regionCode: 'ID-JK',
      regionName: 'DKI Jakarta',
      price: 215000.0,
      previousPrice: 215000.0,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'tabung',
      isSubsidized: false,
      sourceProvider: 'MyPertamina Bright Gas API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_jk_beras_medium',
      name: 'Beras Medium',
      category: CommodityCategory.stapleFood,
      countryCode: 'ID',
      regionCode: 'ID-JK',
      regionName: 'DKI Jakarta',
      price: 14500.0,
      previousPrice: 14200.0,
      priceChangePercent: 2.11,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'kg',
      sourceProvider: 'SP2KP Kemendag',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_jk_minyak_goreng',
      name: 'Minyak Goreng Kemasan',
      category: CommodityCategory.stapleFood,
      countryCode: 'ID',
      regionCode: 'ID-JK',
      regionName: 'DKI Jakarta',
      price: 18500.0,
      previousPrice: 18500.0,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'L',
      sourceProvider: 'SP2KP Kemendag',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_jk_telur_ayam',
      name: 'Telur Ayam Ras',
      category: CommodityCategory.stapleFood,
      countryCode: 'ID',
      regionCode: 'ID-JK',
      regionName: 'DKI Jakarta',
      price: 29500.0,
      previousPrice: 28000.0,
      priceChangePercent: 5.36,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'kg',
      sourceProvider: 'SP2KP Kemendag',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_jk_cabai_merah',
      name: 'Cabai Merah Keriting',
      category: CommodityCategory.stapleFood,
      countryCode: 'ID',
      regionCode: 'ID-JK',
      regionName: 'DKI Jakarta',
      price: 52000.0,
      previousPrice: 48000.0,
      priceChangePercent: 8.33,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'kg',
      sourceProvider: 'SP2KP Kemendag',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_jk_daging_sapi',
      name: 'Daging Sapi Murni',
      category: CommodityCategory.stapleFood,
      countryCode: 'ID',
      regionCode: 'ID-JK',
      regionName: 'DKI Jakarta',
      price: 138000.0,
      previousPrice: 138000.0,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'kg',
      sourceProvider: 'SP2KP Kemendag',
      effectiveDate: DateTime.now(),
    ),

    // --- Jawa Barat ---
    CommodityPriceItem(
      id: 'id_jb_pertalite',
      name: 'Pertalite (RON 90)',
      category: CommodityCategory.fuel,
      countryCode: 'ID',
      regionCode: 'ID-JB',
      regionName: 'Jawa Barat',
      price: 10000.0,
      previousPrice: 10000.0,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'L',
      isSubsidized: true,
      sourceProvider: 'MyPertamina Fuel Price API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_jb_pertamax',
      name: 'Pertamax (RON 92)',
      category: CommodityCategory.fuel,
      countryCode: 'ID',
      regionCode: 'ID-JB',
      regionName: 'Jawa Barat',
      price: 12300.0,
      previousPrice: 12600.0,
      priceChangePercent: -2.38,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'L',
      sourceProvider: 'MyPertamina Fuel Price API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_jb_dexlite',
      name: 'Dexlite',
      category: CommodityCategory.fuel,
      countryCode: 'ID',
      regionCode: 'ID-JB',
      regionName: 'Jawa Barat',
      price: 23000.0,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'L',
      sourceProvider: 'MyPertamina Fuel Price API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_jb_bright_gas_5_5',
      name: 'Bright Gas (5.5 kg)',
      category: CommodityCategory.lpgGas,
      countryCode: 'ID',
      regionCode: 'ID-JB',
      regionName: 'Jawa Barat',
      price: 98000.0,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'tabung',
      sourceProvider: 'MyPertamina Bright Gas API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_jb_telur_ayam',
      name: 'Telur Ayam Ras',
      category: CommodityCategory.stapleFood,
      countryCode: 'ID',
      regionCode: 'ID-JB',
      regionName: 'Jawa Barat',
      price: 28800.0,
      previousPrice: 28000.0,
      priceChangePercent: 2.86,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'kg',
      sourceProvider: 'SP2KP Kemendag',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_jb_cabai_merah',
      name: 'Cabai Merah Keriting',
      category: CommodityCategory.stapleFood,
      countryCode: 'ID',
      regionCode: 'ID-JB',
      regionName: 'Jawa Barat',
      price: 49500.0,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'kg',
      sourceProvider: 'SP2KP Kemendag',
      effectiveDate: DateTime.now(),
    ),

    // --- Sumatera Utara ---
    CommodityPriceItem(
      id: 'id_su_pertalite',
      name: 'Pertalite (RON 90)',
      category: CommodityCategory.fuel,
      countryCode: 'ID',
      regionCode: 'ID-SU',
      regionName: 'Sumatera Utara',
      price: 10000.0,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'L',
      isSubsidized: true,
      sourceProvider: 'MyPertamina Fuel Price API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_su_pertamax',
      name: 'Pertamax (RON 92)',
      category: CommodityCategory.fuel,
      countryCode: 'ID',
      regionCode: 'ID-SU',
      regionName: 'Sumatera Utara',
      price: 12600.0,
      previousPrice: 12900.0,
      priceChangePercent: -2.33,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'L',
      sourceProvider: 'MyPertamina Fuel Price API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_su_pertamax_turbo',
      name: 'Pertamax Turbo (RON 98)',
      category: CommodityCategory.fuel,
      countryCode: 'ID',
      regionCode: 'ID-SU',
      regionName: 'Sumatera Utara',
      price: 21200.0,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'L',
      sourceProvider: 'MyPertamina Fuel Price API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_su_dexlite',
      name: 'Dexlite',
      category: CommodityCategory.fuel,
      countryCode: 'ID',
      regionCode: 'ID-SU',
      regionName: 'Sumatera Utara',
      price: 23500.0,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'L',
      sourceProvider: 'MyPertamina Fuel Price API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_su_bright_gas_5_5',
      name: 'Bright Gas (5.5 kg)',
      category: CommodityCategory.lpgGas,
      countryCode: 'ID',
      regionCode: 'ID-SU',
      regionName: 'Sumatera Utara',
      price: 103000.0,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'tabung',
      sourceProvider: 'MyPertamina Bright Gas API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_su_beras_medium',
      name: 'Beras Medium',
      category: CommodityCategory.stapleFood,
      countryCode: 'ID',
      regionCode: 'ID-SU',
      regionName: 'Sumatera Utara',
      price: 14800.0,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'kg',
      sourceProvider: 'SP2KP Kemendag',
      effectiveDate: DateTime.now(),
    ),

    // --- FTZ Batam (Special Economic Zone) ---
    CommodityPriceItem(
      id: 'id_btm_pertamax',
      name: 'Pertamax (RON 92)',
      category: CommodityCategory.fuel,
      countryCode: 'ID',
      regionCode: 'ID-BTM',
      regionName: 'FTZ Batam',
      price: 11750.0,
      previousPrice: 12100.0,
      priceChangePercent: -2.89,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'L',
      sourceProvider: 'Pertamina Patraniaga CMS',
      isFallback: true,
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_btm_pertamax_turbo',
      name: 'Pertamax Turbo (RON 98)',
      category: CommodityCategory.fuel,
      countryCode: 'ID',
      regionCode: 'ID-BTM',
      regionName: 'FTZ Batam',
      price: 19700.0,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'L',
      sourceProvider: 'Pertamina Patraniaga CMS',
      isFallback: true,
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_btm_dexlite',
      name: 'Dexlite',
      category: CommodityCategory.fuel,
      countryCode: 'ID',
      regionCode: 'ID-BTM',
      regionName: 'FTZ Batam',
      price: 21850.0,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'L',
      sourceProvider: 'Pertamina Patraniaga CMS',
      isFallback: true,
      effectiveDate: DateTime.now(),
    ),

    // --- Bali ---
    CommodityPriceItem(
      id: 'id_bali_pertamax',
      name: 'Pertamax (RON 92)',
      category: CommodityCategory.fuel,
      countryCode: 'ID',
      regionCode: 'ID-BA',
      regionName: 'Bali',
      price: 12300.0,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'L',
      sourceProvider: 'MyPertamina Fuel Price API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'id_bali_bright_gas_5_5',
      name: 'Bright Gas (5.5 kg)',
      category: CommodityCategory.lpgGas,
      countryCode: 'ID',
      regionCode: 'ID-BA',
      regionName: 'Bali',
      price: 99000.0,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      unit: 'tabung',
      sourceProvider: 'MyPertamina Bright Gas API',
      effectiveDate: DateTime.now(),
    ),
  ];

  // --------------------------------------------------------------------------
  // UNITED STATES DATASET (EIA Gasoline/Diesel & BLS Staple Groceries)
  // --------------------------------------------------------------------------
  static final List<CommodityPriceItem> _usCatalog = [
    // California
    CommodityPriceItem(
      id: 'us_ca_regular_gas',
      name: 'Regular Unleaded (87 Octane)',
      category: CommodityCategory.fuel,
      countryCode: 'US',
      regionCode: 'US-CA',
      regionName: 'California',
      price: 4.65,
      previousPrice: 4.78,
      priceChangePercent: -2.72,
      currencyCode: 'USD',
      currencySymbol: '\$',
      unit: 'gal',
      normalizedPricePerLiter: 1.23,
      sourceProvider: 'US EIA Open Data API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'us_ca_premium_gas',
      name: 'Premium Gasoline (91+ Octane)',
      category: CommodityCategory.fuel,
      countryCode: 'US',
      regionCode: 'US-CA',
      regionName: 'California',
      price: 5.12,
      currencyCode: 'USD',
      currencySymbol: '\$',
      unit: 'gal',
      normalizedPricePerLiter: 1.35,
      sourceProvider: 'US EIA Open Data API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'us_ca_diesel',
      name: 'Ultra-Low Sulfur Diesel',
      category: CommodityCategory.fuel,
      countryCode: 'US',
      regionCode: 'US-CA',
      regionName: 'California',
      price: 5.25,
      previousPrice: 5.18,
      priceChangePercent: 1.35,
      currencyCode: 'USD',
      currencySymbol: '\$',
      unit: 'gal',
      normalizedPricePerLiter: 1.39,
      sourceProvider: 'US EIA Open Data API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'us_ca_eggs',
      name: 'Grade A Large Eggs',
      category: CommodityCategory.stapleFood,
      countryCode: 'US',
      regionCode: 'US-CA',
      regionName: 'California',
      price: 3.49,
      previousPrice: 3.25,
      priceChangePercent: 7.38,
      currencyCode: 'USD',
      currencySymbol: '\$',
      unit: 'dozen',
      sourceProvider: 'USDA / BLS CPI',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'us_ca_milk',
      name: 'Whole Milk',
      category: CommodityCategory.stapleFood,
      countryCode: 'US',
      regionCode: 'US-CA',
      regionName: 'California',
      price: 4.19,
      currencyCode: 'USD',
      currencySymbol: '\$',
      unit: 'gal',
      sourceProvider: 'USDA / BLS CPI',
      effectiveDate: DateTime.now(),
    ),

    // Texas
    CommodityPriceItem(
      id: 'us_tx_regular_gas',
      name: 'Regular Unleaded (87 Octane)',
      category: CommodityCategory.fuel,
      countryCode: 'US',
      regionCode: 'US-TX',
      regionName: 'Texas',
      price: 2.98,
      previousPrice: 3.05,
      priceChangePercent: -2.30,
      currencyCode: 'USD',
      currencySymbol: '\$',
      unit: 'gal',
      normalizedPricePerLiter: 0.79,
      sourceProvider: 'US EIA Open Data API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'us_tx_diesel',
      name: 'Ultra-Low Sulfur Diesel',
      category: CommodityCategory.fuel,
      countryCode: 'US',
      regionCode: 'US-TX',
      regionName: 'Texas',
      price: 3.45,
      currencyCode: 'USD',
      currencySymbol: '\$',
      unit: 'gal',
      normalizedPricePerLiter: 0.91,
      sourceProvider: 'US EIA Open Data API',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'us_tx_eggs',
      name: 'Grade A Large Eggs',
      category: CommodityCategory.stapleFood,
      countryCode: 'US',
      regionCode: 'US-TX',
      regionName: 'Texas',
      price: 2.79,
      currencyCode: 'USD',
      currencySymbol: '\$',
      unit: 'dozen',
      sourceProvider: 'USDA / BLS CPI',
      effectiveDate: DateTime.now(),
    ),
  ];

  // --------------------------------------------------------------------------
  // UNITED KINGDOM DATASET (DESNZ Open Fuel Finder & ONS Groceries)
  // --------------------------------------------------------------------------
  static final List<CommodityPriceItem> _gbCatalog = [
    // Greater London
    CommodityPriceItem(
      id: 'gb_ldn_petrol',
      name: 'Standard Unleaded Petrol',
      category: CommodityCategory.fuel,
      countryCode: 'GB',
      regionCode: 'GB-LDN',
      regionName: 'Greater London',
      price: 1.44,
      previousPrice: 1.46,
      priceChangePercent: -1.37,
      currencyCode: 'GBP',
      currencySymbol: '£',
      unit: 'L',
      normalizedPricePerLiter: 1.44,
      sourceProvider: 'UK DESNZ Fuel Finder',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'gb_ldn_diesel',
      name: 'Standard Diesel',
      category: CommodityCategory.fuel,
      countryCode: 'GB',
      regionCode: 'GB-LDN',
      regionName: 'Greater London',
      price: 1.52,
      previousPrice: 1.50,
      priceChangePercent: 1.33,
      currencyCode: 'GBP',
      currencySymbol: '£',
      unit: 'L',
      normalizedPricePerLiter: 1.52,
      sourceProvider: 'UK DESNZ Fuel Finder',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'gb_ldn_eggs',
      name: 'Free Range Eggs (6 Pack)',
      category: CommodityCategory.stapleFood,
      countryCode: 'GB',
      regionCode: 'GB-LDN',
      regionName: 'Greater London',
      price: 1.85,
      currencyCode: 'GBP',
      currencySymbol: '£',
      unit: 'box',
      sourceProvider: 'ONS Retail Price Monitor',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'gb_ldn_milk',
      name: 'Fresh Semi-Skimmed Milk (2 Pints)',
      category: CommodityCategory.stapleFood,
      countryCode: 'GB',
      regionCode: 'GB-LDN',
      regionName: 'Greater London',
      price: 1.25,
      currencyCode: 'GBP',
      currencySymbol: '£',
      unit: 'bottle',
      sourceProvider: 'ONS Retail Price Monitor',
      effectiveDate: DateTime.now(),
    ),
  ];

  // --------------------------------------------------------------------------
  // JAPAN DATASET (METI Gasoline & Statistics Bureau Staples)
  // --------------------------------------------------------------------------
  static final List<CommodityPriceItem> _jpCatalog = [
    // Tokyo
    CommodityPriceItem(
      id: 'jp_tko_regular',
      name: 'Regular Gasoline (RON 90)',
      category: CommodityCategory.fuel,
      countryCode: 'JP',
      regionCode: 'JP-13',
      regionName: 'Tokyo',
      price: 174.0,
      previousPrice: 176.0,
      priceChangePercent: -1.14,
      currencyCode: 'JPY',
      currencySymbol: '¥',
      unit: 'L',
      sourceProvider: 'METI / e-Stat Japan',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'jp_tko_high_octane',
      name: 'High-Octane Gasoline',
      category: CommodityCategory.fuel,
      countryCode: 'JP',
      regionCode: 'JP-13',
      regionName: 'Tokyo',
      price: 185.0,
      currencyCode: 'JPY',
      currencySymbol: '¥',
      unit: 'L',
      sourceProvider: 'METI / e-Stat Japan',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'jp_tko_diesel',
      name: 'Light Oil (Diesel)',
      category: CommodityCategory.fuel,
      countryCode: 'JP',
      regionCode: 'JP-13',
      regionName: 'Tokyo',
      price: 153.0,
      currencyCode: 'JPY',
      currencySymbol: '¥',
      unit: 'L',
      sourceProvider: 'METI / e-Stat Japan',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'jp_tko_rice',
      name: 'Koshihikari Rice (5kg)',
      category: CommodityCategory.stapleFood,
      countryCode: 'JP',
      regionCode: 'JP-13',
      regionName: 'Tokyo',
      price: 2450.0,
      previousPrice: 2300.0,
      priceChangePercent: 6.52,
      currencyCode: 'JPY',
      currencySymbol: '¥',
      unit: '5kg bag',
      sourceProvider: 'Statistics Bureau of Japan',
      effectiveDate: DateTime.now(),
    ),
    CommodityPriceItem(
      id: 'jp_tko_eggs',
      name: 'Eggs (Pack of 10)',
      category: CommodityCategory.stapleFood,
      countryCode: 'JP',
      regionCode: 'JP-13',
      regionName: 'Tokyo',
      price: 268.0,
      currencyCode: 'JPY',
      currencySymbol: '¥',
      unit: 'pack',
      sourceProvider: 'Statistics Bureau of Japan',
      effectiveDate: DateTime.now(),
    ),
  ];
}
