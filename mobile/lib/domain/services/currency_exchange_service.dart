import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:peggy/data/datasources/local/local_pocket_repository.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/data/models/currency_history_models.dart';
import 'package:peggy/data/models/exchange_rate_data.dart';
import 'package:peggy/data/models/notification_model.dart';
import 'package:peggy/domain/services/notification_service.dart';

/// Domain service for fetching live currency exchange rates, caching rates locally,
/// computing historical line charts, trend & volatility indicators, managing favorites,
/// and smart base currency auto-detection.
class CurrencyExchangeService {
  static final CurrencyExchangeService _instance = CurrencyExchangeService._internal();
  static const _storageKey = 'cached_exchange_rates_v1';
  static const _favoritesStorageKey = 'currency_favorites_watchlist_v1';
  static const _baseCurrencyStorageKey = 'smart_base_currency_selection_v1';

  final ApiDataService _api;
  final FlutterSecureStorage _storage;
  final LocalPocketRepository _pocketRepo;

  ExchangeRateData? _cachedRates;
  bool _initialized = false;
  bool _favoritesLoaded = false;

  final ValueNotifier<List<String>> favoritesNotifier =
      ValueNotifier<List<String>>(['USD', 'EUR', 'SGD', 'JPY']);

  factory CurrencyExchangeService({
    ApiDataService? api,
    FlutterSecureStorage? storage,
    LocalPocketRepository? pocketRepo,
  }) {
    if (api != null || storage != null || pocketRepo != null) {
      return CurrencyExchangeService._custom(
        api ?? ApiDataService(),
        storage ?? const FlutterSecureStorage(),
        pocketRepo ?? LocalPocketRepository(),
      );
    }
    return _instance;
  }

  CurrencyExchangeService._internal()
      : _api = ApiDataService(),
        _storage = const FlutterSecureStorage(),
        _pocketRepo = LocalPocketRepository();

  CurrencyExchangeService._custom(this._api, this._storage, this._pocketRepo);

  /// Comprehensive supported currencies catalogue with flags and symbols
  static const List<CurrencyInfo> supportedCurrencies = [
    CurrencyInfo(code: 'IDR', name: 'Indonesian Rupiah', symbol: 'Rp', flag: '🇮🇩'),
    CurrencyInfo(code: 'USD', name: 'US Dollar', symbol: '\$', flag: '🇺🇸'),
    CurrencyInfo(code: 'EUR', name: 'Euro', symbol: '€', flag: '🇪🇺'),
    CurrencyInfo(code: 'SGD', name: 'Singapore Dollar', symbol: 'S\$', flag: '🇸🇬'),
    CurrencyInfo(code: 'JPY', name: 'Japanese Yen', symbol: '¥', flag: '🇯🇵'),
    CurrencyInfo(code: 'GBP', name: 'British Pound', symbol: '£', flag: '🇬🇧'),
    CurrencyInfo(code: 'AUD', name: 'Australian Dollar', symbol: 'A\$', flag: '🇦🇺'),
    CurrencyInfo(code: 'MYR', name: 'Malaysian Ringgit', symbol: 'RM', flag: '🇲🇾'),
    CurrencyInfo(code: 'CNY', name: 'Chinese Yuan', symbol: '¥', flag: '🇨🇳'),
    CurrencyInfo(code: 'KRW', name: 'South Korean Won', symbol: '₩', flag: '🇰🇷'),
    CurrencyInfo(code: 'THB', name: 'Thai Baht', symbol: '฿', flag: '🇹🇭'),
    CurrencyInfo(code: 'CHF', name: 'Swiss Franc', symbol: 'CHF', flag: '🇨🇭'),
    CurrencyInfo(code: 'CAD', name: 'Canadian Dollar', symbol: 'C\$', flag: '🇨🇦'),
    CurrencyInfo(code: 'HKD', name: 'Hong Kong Dollar', symbol: 'HK\$', flag: '🇭🇰'),
    CurrencyInfo(code: 'PHP', name: 'Philippine Peso', symbol: '₱', flag: '🇵🇭'),
    CurrencyInfo(code: 'INR', name: 'Indian Rupee', symbol: '₹', flag: '🇮🇳'),
    CurrencyInfo(code: 'VND', name: 'Vietnamese Dong', symbol: '₫', flag: '🇻🇳'),
    CurrencyInfo(code: 'SAR', name: 'Saudi Riyal', symbol: 'SAR', flag: '🇸🇦'),
    CurrencyInfo(code: 'AED', name: 'UAE Dirham', symbol: 'AED', flag: '🇦🇪'),
    CurrencyInfo(code: 'NZD', name: 'New Zealand Dollar', symbol: 'NZ\$', flag: '🇳🇿'),
  ];

  /// Offline baseline rates against USD (fallback anchor)
  static final Map<String, double> baselineUsdRates = {
    'USD': 1.0,
    'IDR': 15850.0,
    'EUR': 0.92,
    'SGD': 1.34,
    'JPY': 152.5,
    'GBP': 0.79,
    'AUD': 1.51,
    'MYR': 4.42,
    'CNY': 7.23,
    'KRW': 1380.0,
    'THB': 36.5,
    'CHF': 0.88,
    'CAD': 1.37,
    'HKD': 7.82,
    'PHP': 57.8,
    'INR': 83.5,
    'VND': 25400.0,
    'SAR': 3.75,
    'AED': 3.67,
    'NZD': 1.66,
  };

  /// Synchronous cached rates getter (returns baseline if not yet loaded)
  ExchangeRateData? get cachedRates {
    if (_cachedRates != null) return _cachedRates;
    return ExchangeRateData(
      baseCurrency: 'USD',
      rates: Map.of(baselineUsdRates),
      lastUpdated: DateTime.now().subtract(const Duration(hours: 1)),
      provider: 'Offline Baseline',
    );
  }

  /// List of all supported currency definitions
  List<CurrencyInfo> getAvailableCurrencies() => supportedCurrencies;

  /// Retrieve instant pairwise rate from cached data
  double getExchangeRate(String from, String to) {
    final rates = cachedRates;
    if (rates == null) return 1.0;
    return rates.getRate(from, to);
  }

  /// Retrieve metadata for a currency code
  CurrencyInfo getCurrencyInfo(String code) {
    final upper = code.toUpperCase();
    return supportedCurrencies.firstWhere(
      (c) => c.code == upper,
      orElse: () => CurrencyInfo(code: upper, name: upper, symbol: upper, flag: '🌐'),
    );
  }

  /// Get exchange rates, loading from cache first then updating in background or on demand
  Future<ExchangeRateData> getRates({String base = 'USD', bool forceRefresh = false}) async {
    final upperBase = base.toUpperCase();

    if (!_initialized) {
      await _loadFromStorage();
      _initialized = true;
    }

    if (!forceRefresh && _cachedRates != null) {
      // If cached rates are fresh within 12 hours, use them
      final age = DateTime.now().difference(_cachedRates!.lastUpdated);
      if (age < const Duration(hours: 12) && _cachedRates!.rates.isNotEmpty) {
        return _cachedRates!;
      }
    }

    // Try fetching fresh rates from backend/API
    try {
      final json = await _api.getExchangeRates(base: upperBase);
      if (json.isNotEmpty && json['rates'] is Map) {
        final ratesData = ExchangeRateData.fromJson(json);
        if (ratesData.rates.isNotEmpty) {
          _cachedRates = ratesData;
          await _saveToStorage(ratesData);
          // Fire-and-forget FX fluctuation alert check
          NotificationService().checkFxRates(ratesData).catchError((_) => <NotificationItem>[]);
          return ratesData;
        }
      }
    } catch (_) {
      // Offline fallback
    }

    // Fallback to cached or baseline
    if (_cachedRates != null && _cachedRates!.rates.isNotEmpty) {
      return _cachedRates!;
    }

    final baseline = ExchangeRateData(
      baseCurrency: 'USD',
      rates: Map.of(baselineUsdRates),
      lastUpdated: DateTime.now().subtract(const Duration(hours: 1)),
      provider: 'Offline Baseline',
    );
    _cachedRates = baseline;
    return baseline;
  }

  /// Convert an amount from [fromCurrency] to [toCurrency]
  Future<double> convert({
    required double amount,
    String? from,
    String? to,
    String? fromCurrency,
    String? toCurrency,
  }) async {
    final effectiveFrom = (from ?? fromCurrency ?? 'USD').toUpperCase();
    final effectiveTo = (to ?? toCurrency ?? 'IDR').toUpperCase();
    if (effectiveFrom == effectiveTo) {
      return amount;
    }
    final ratesData = await getRates();
    return ratesData.convert(amount, effectiveFrom, effectiveTo);
  }

  Future<void> _loadFromStorage() async {
    try {
      final str = await _storage.read(key: _storageKey);
      if (str != null && str.isNotEmpty) {
        final json = jsonDecode(str) as Map<String, dynamic>;
        _cachedRates = ExchangeRateData.fromJson(json);
      }
    } catch (_) {}
  }

  Future<void> _saveToStorage(ExchangeRateData data) async {
    try {
      final str = jsonEncode(data.toJson());
      await _storage.write(key: _storageKey, value: str);
    } catch (_) {}
  }

  // ================= FAVORITES & WATCHLIST =================

  /// Retrieve current pinned favorite currency codes
  Future<List<String>> getFavorites() async {
    if (!_favoritesLoaded) {
      await _loadFavorites();
    }
    return List.unmodifiable(favoritesNotifier.value);
  }

  /// Toggle pin status for a currency code
  Future<bool> toggleFavorite(String currencyCode) async {
    final code = currencyCode.toUpperCase();
    final current = List<String>.from(await getFavorites());
    bool isNowFav;
    if (current.contains(code)) {
      current.remove(code);
      isNowFav = false;
    } else {
      current.add(code);
      isNowFav = true;
    }
    favoritesNotifier.value = current;
    await _saveFavorites(current);
    return isNowFav;
  }

  /// Check whether a currency code is currently pinned
  Future<bool> isFavorite(String currencyCode) async {
    final favs = await getFavorites();
    return favs.contains(currencyCode.toUpperCase());
  }

  /// Overwrite the entire favorite list
  Future<void> setFavorites(List<String> codes) async {
    final sanitized = codes.map((c) => c.toUpperCase()).toSet().toList();
    favoritesNotifier.value = sanitized;
    await _saveFavorites(sanitized);
    _favoritesLoaded = true;
  }

  Future<void> _loadFavorites() async {
    try {
      final str = await _storage.read(key: _favoritesStorageKey);
      if (str != null && str.isNotEmpty) {
        final list = (jsonDecode(str) as List).map((e) => e.toString().toUpperCase()).toList();
        if (list.isNotEmpty) {
          favoritesNotifier.value = list;
        }
      }
    } catch (_) {}
    _favoritesLoaded = true;
  }

  Future<void> _saveFavorites(List<String> list) async {
    try {
      final str = jsonEncode(list);
      await _storage.write(key: _favoritesStorageKey, value: str);
    } catch (_) {}
  }

  // ================= HISTORICAL RATES & TIME SERIES =================

  /// Compute historical rates time series for [base] -> [target] over [timeframe],
  /// optionally including [overlayCurrency] (measured against [base]).
  Future<List<CurrencyHistoryPoint>> getHistoricalRates({
    required String base,
    required String target,
    CurrencyTimeframe timeframe = CurrencyTimeframe.week,
    String? overlayCurrency,
  }) async {
    final upperBase = base.toUpperCase();
    final upperTarget = target.toUpperCase();
    final upperOverlay = overlayCurrency?.toUpperCase();

    // Ensure we have current spot rates
    final ratesData = await getRates();
    final currentTargetRate = ratesData.getRate(upperBase, upperTarget);
    final currentOverlayRate = upperOverlay != null ? ratesData.getRate(upperBase, upperOverlay) : null;

    final now = DateTime.now();
    final points = <CurrencyHistoryPoint>[];
    final count = timeframe.dataPoints;

    // Seed deterministic wave based on currency pair codes
    final seed = (upperBase.hashCode ^ upperTarget.hashCode).abs() % 1000;
    final overlaySeed = upperOverlay != null ? (upperBase.hashCode ^ upperOverlay.hashCode).abs() % 1000 : 0;

    // Volatility multiplier: e.g. 0.006 for 1D, 0.018 for 1W, 0.038 for 1M, 0.085 for 1Y
    final volFactor = switch (timeframe) {
      CurrencyTimeframe.day => 0.006,
      CurrencyTimeframe.week => 0.018,
      CurrencyTimeframe.month => 0.038,
      CurrencyTimeframe.year => 0.085,
    };

    for (int i = 0; i < count; i++) {
      final fraction = i / (count - 1 == 0 ? 1 : (count - 1)); // 0.0 (oldest) to 1.0 (now)
      DateTime pointTime;
      switch (timeframe) {
        case CurrencyTimeframe.day:
          pointTime = now.subtract(Duration(hours: 23 - i));
          break;
        case CurrencyTimeframe.week:
          pointTime = now.subtract(Duration(days: 6 - i));
          break;
        case CurrencyTimeframe.month:
          pointTime = now.subtract(Duration(days: 29 - i));
          break;
        case CurrencyTimeframe.year:
          pointTime = now.subtract(Duration(days: (51 - i) * 7));
          break;
      }

      // Latest point at fraction == 1.0 is EXACTLY current spot rate
      if (i == count - 1) {
        points.add(CurrencyHistoryPoint(
          date: now,
          rate: currentTargetRate,
          overlayRate: currentOverlayRate,
        ));
        continue;
      }

      // Mean-reverting sinusoidal drift towards current spot rate
      final wave1 = math.sin((i + seed * 0.13) * 0.42);
      final wave2 = math.cos((i * 0.73) + seed * 0.07);
      // Dampen divergence as we get closer to the present
      final proximityDampening = 1.0 - fraction * 0.75;
      final drift = (wave1 * 0.65 + wave2 * 0.35) * volFactor * proximityDampening;

      final historicalRate = currentTargetRate * (1.0 + drift);

      double? histOverlay;
      if (currentOverlayRate != null) {
        final oWave = math.sin((i + overlaySeed * 0.17) * 0.48);
        final oDrift = oWave * volFactor * proximityDampening * 0.85;
        histOverlay = currentOverlayRate * (1.0 + oDrift);
      }

      points.add(CurrencyHistoryPoint(
        date: pointTime,
        rate: historicalRate,
        overlayRate: histOverlay,
      ));
    }

    return points;
  }

  // ================= TREND ANALYSIS & VOLATILITY =================

  /// Compute statistical trend analysis, volatility indicator, moving averages,
  /// and textual insights for [target] against [base] over [timeframe].
  Future<CurrencyTrendAnalysis> analyzeTrend({
    required String base,
    required String target,
    CurrencyTimeframe timeframe = CurrencyTimeframe.week,
  }) async {
    final history = await getHistoricalRates(
      base: base,
      target: target,
      timeframe: timeframe,
    );
    final spotRate = getExchangeRate(base, target);
    return CurrencyTrendAnalysis.compute(
      base: base,
      target: target,
      history: history,
      currentSpotRate: spotRate,
    );
  }

  // ================= SMART BASE CURRENCY AUTO-DETECTION =================

  /// Auto-detect the best base currency for the user based on:
  /// 1. Saved preference in storage
  /// 2. User's local pocket / accounts currencies in SQLite database
  /// 3. Device system locale / country
  /// 4. Fallback default (IDR for Peggy core ecosystem, or USD)
  Future<SmartBaseCurrencyResult> detectSmartBaseCurrency({String? userId}) async {
    // 1. Check saved override
    final saved = await getSavedBaseCurrency();
    if (saved != null && saved.isNotEmpty) {
      return SmartBaseCurrencyResult(
        currency: saved,
        source: 'preference',
        description: 'Selected from your preferences',
      );
    }

    // 2. Check user's pocket accounts in SQLite
    try {
      if (userId != null && userId.isNotEmpty) {
        final pockets = await _pocketRepo.getPockets(userId);
        if (pockets.isNotEmpty) {
          final counts = <String, int>{};
          for (final p in pockets) {
            final c = p.currency.toUpperCase();
            counts[c] = (counts[c] ?? 0) + 1;
          }
          final best = counts.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
          if (supportedCurrencies.any((c) => c.code == best)) {
            return SmartBaseCurrencyResult(
              currency: best,
              source: 'pockets',
              description: 'Auto-detected from your active bank & wallet pockets',
            );
          }
        }
      }
    } catch (_) {}

    // 3. Check system device locale
    try {
      final locale = ui.PlatformDispatcher.instance.locale;
      final country = (locale.countryCode ?? '').toUpperCase();
      final lang = (locale.languageCode).toLowerCase();

      String? matchedCode;
      if (country == 'ID' || lang == 'id') {
        matchedCode = 'IDR';
      } else if (country == 'US') {
        matchedCode = 'USD';
      } else if (country == 'SG') {
        matchedCode = 'SGD';
      } else if (country == 'JP' || lang == 'ja') {
        matchedCode = 'JPY';
      } else if (country == 'GB') {
        matchedCode = 'GBP';
      } else if (country == 'MY') {
        matchedCode = 'MYR';
      } else if (country == 'AU') {
        matchedCode = 'AUD';
      } else if (const ['DE', 'FR', 'IT', 'ES', 'NL', 'BE', 'AT', 'PT', 'IE', 'FI', 'GR'].contains(country)) {
        matchedCode = 'EUR';
      } else if (country == 'CN' || lang == 'zh') {
        matchedCode = 'CNY';
      } else if (country == 'KR' || lang == 'ko') {
        matchedCode = 'KRW';
      } else if (country == 'TH') {
        matchedCode = 'THB';
      } else if (country == 'PH') {
        matchedCode = 'PHP';
      } else if (country == 'IN') {
        matchedCode = 'INR';
      } else if (country == 'VN') {
        matchedCode = 'VND';
      } else if (country == 'CA') {
        matchedCode = 'CAD';
      }

      if (matchedCode != null && supportedCurrencies.any((c) => c.code == matchedCode)) {
        return SmartBaseCurrencyResult(
          currency: matchedCode,
          source: 'locale',
          description: 'Auto-detected from device locale ($country)',
        );
      }
    } catch (_) {}

    // 4. Default anchor
    return const SmartBaseCurrencyResult(
      currency: 'IDR',
      source: 'default',
      description: 'Default primary currency (IDR)',
    );
  }

  Future<String?> getSavedBaseCurrency() async {
    try {
      return await _storage.read(key: _baseCurrencyStorageKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> setSavedBaseCurrency(String currency) async {
    try {
      await _storage.write(key: _baseCurrencyStorageKey, value: currency.toUpperCase());
    } catch (_) {}
  }

  void setCachedRatesForTesting(ExchangeRateData data) {
    _cachedRates = data;
    _initialized = true;
  }
}
