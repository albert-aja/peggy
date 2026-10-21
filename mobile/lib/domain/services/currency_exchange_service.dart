import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/data/models/exchange_rate_data.dart';

/// Domain service for fetching live currency exchange rates, caching rates locally,
/// and computing instant currency conversion calculations.
class CurrencyExchangeService {
  static final CurrencyExchangeService _instance = CurrencyExchangeService._internal();
  static const _storageKey = 'cached_exchange_rates_v1';

  final ApiDataService _api;
  final FlutterSecureStorage _storage;

  ExchangeRateData? _cachedRates;
  bool _initialized = false;

  factory CurrencyExchangeService({
    ApiDataService? api,
    FlutterSecureStorage? storage,
  }) {
    if (api != null || storage != null) {
      return CurrencyExchangeService._custom(
        api ?? ApiDataService(),
        storage ?? const FlutterSecureStorage(),
      );
    }
    return _instance;
  }

  CurrencyExchangeService._internal()
      : _api = ApiDataService(),
        _storage = const FlutterSecureStorage();

  CurrencyExchangeService._custom(this._api, this._storage);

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
      final json = await _api.getExchangeRates(base: 'USD');
      if (json.isNotEmpty && json['rates'] is Map) {
        final ratesData = ExchangeRateData.fromJson(json);
        if (ratesData.rates.isNotEmpty) {
          _cachedRates = ratesData;
          await _saveToStorage(ratesData);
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

  void setCachedRatesForTesting(ExchangeRateData data) {
    _cachedRates = data;
    _initialized = true;
  }
}
