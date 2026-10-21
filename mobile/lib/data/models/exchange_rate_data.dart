/// Model representing currency exchange rates against a base currency.
class ExchangeRateData {
  final String baseCurrency;
  final Map<String, double> rates;
  final DateTime lastUpdated;
  final String provider;

  ExchangeRateData({
    String? baseCurrency,
    String? base,
    required this.rates,
    DateTime? lastUpdated,
    DateTime? date,
    this.provider = 'Open Exchange',
  }) : baseCurrency = (baseCurrency ?? base ?? 'USD'),
       lastUpdated = (lastUpdated ?? date ?? DateTime.now());

  /// Convert an amount from [fromCurrency] to [toCurrency] using available rates
  double convert(double amount, String fromCurrency, String toCurrency) {
    if (amount == 0) return 0.0;
    final from = fromCurrency.toUpperCase();
    final to = toCurrency.toUpperCase();
    if (from == to) return amount;

    final base = baseCurrency.toUpperCase();

    // Direct from base
    if (from == base) {
      final rate = rates[to];
      if (rate != null && rate > 0) return amount * rate;
    }

    // Direct to base
    if (to == base) {
      final rate = rates[from];
      if (rate != null && rate > 0) return amount / rate;
    }

    // Cross-rate via base currency
    final fromRate = from == base ? 1.0 : rates[from];
    final toRate = to == base ? 1.0 : rates[to];

    if (fromRate != null && toRate != null && fromRate > 0) {
      final amountInBase = amount / fromRate;
      return amountInBase * toRate;
    }

    return amount;
  }

  /// Getter alias for baseCurrency
  String get base => baseCurrency;

  /// Get exchange rate of 1 unit of [from] in terms of [to]
  double getRate(String from, String to) {
    return convert(1.0, from, to);
  }

  /// Alias for getRate
  double calculateRate(String from, String to) => getRate(from, to);

  Map<String, dynamic> toJson() => {
    'baseCurrency': baseCurrency,
    'rates': rates,
    'lastUpdated': lastUpdated.toIso8601String(),
    'provider': provider,
  };

  factory ExchangeRateData.fromJson(Map<String, dynamic> json) {
    final rawRates = json['rates'] as Map<String, dynamic>? ?? {};
    final parsedRates = <String, double>{};
    rawRates.forEach((key, value) {
      if (value is num) {
        parsedRates[key.toUpperCase()] = value.toDouble();
      }
    });

    return ExchangeRateData(
      baseCurrency: (json['baseCurrency'] as String?)?.toUpperCase() ?? 'USD',
      rates: parsedRates,
      lastUpdated: DateTime.tryParse(json['lastUpdated']?.toString() ?? '') ?? DateTime.now(),
      provider: json['provider'] as String? ?? 'Open Exchange',
    );
  }
}

/// Metadata about a supported currency
class CurrencyInfo {
  final String code;
  final String name;
  final String symbol;
  final String flag;

  const CurrencyInfo({
    required this.code,
    required this.name,
    required this.symbol,
    required this.flag,
  });

  static const List<CurrencyInfo> all = [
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

  static CurrencyInfo getInfo(String code) {
    final upper = code.toUpperCase();
    return all.firstWhere(
      (c) => c.code == upper,
      orElse: () => CurrencyInfo(code: upper, name: upper, symbol: upper, flag: '🌐'),
    );
  }
}
