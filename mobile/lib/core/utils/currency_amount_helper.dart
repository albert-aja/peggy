import 'package:intl/intl.dart';
import 'package:peggy/domain/services/peep_shield_service.dart';

/// Preset range model for filtering transactions and calendar feeds.
class CurrencyRangePreset {
  final String label;
  final String shortLabel;
  final double? min;
  final double? max;

  const CurrencyRangePreset({
    required this.label,
    required this.shortLabel,
    this.min,
    this.max,
  });

  bool matches(double amount) {
    if (min != null && amount < min!) return false;
    if (max != null && amount > max!) return false;
    return true;
  }
}

/// Helper utility for currency-aware amount formatting, preset range generation,
/// nominal insertion pills, and range slider configuration.
class CurrencyAmountHelper {
  /// Map of currency codes to their display symbols.
  static const Map<String, String> currencySymbols = {
    'IDR': 'Rp',
    'USD': r'$',
    'EUR': '€',
    'SGD': r'S$',
    'MYR': 'RM',
    'JPY': '¥',
    'GBP': '£',
    'AUD': r'A$',
    'KRW': '₩',
    'VND': '₫',
    'CNY': '¥',
    'THB': '฿',
    'PHP': '₱',
    'INR': '₹',
    'CAD': r'C$',
    'CHF': 'CHF',
    'HKD': r'HK$',
    'SAR': 'SAR',
    'AED': 'AED',
    'NZD': r'NZ$',
  };

  /// Currencies that do not use fractional cents/decimals in daily accounting.
  static const Set<String> zeroDecimalCurrencies = {
    'IDR',
    'JPY',
    'KRW',
    'VND',
  };

  /// Returns currency symbol for given code (defaults to code itself).
  static String getSymbol(String currencyCode) {
    final code = currencyCode.toUpperCase().trim();
    return currencySymbols[code] ?? code;
  }

  /// Whether currency is zero-decimal.
  static bool isZeroDecimal(String currencyCode) {
    return zeroDecimalCurrencies.contains(currencyCode.toUpperCase().trim());
  }

  /// Formats amount nicely according to the currency.
  /// e.g. IDR: "Rp 50.000", USD: "$50.00" or "$50".
  static String formatAmount(
    double amount,
    String currencyCode, {
    bool compact = false,
    bool includeSymbol = true,
  }) {
    final code = currencyCode.toUpperCase().trim();
    final symbol = includeSymbol ? '${getSymbol(code)} ' : '';
    final isZeroDec = isZeroDecimal(code);

    if (PeepMask.active) return '${symbol}${PeepMask.stars}';

    if (compact) {
      if (isZeroDec) {
        if (amount >= 1000000) {
          final m = amount / 1000000;
          return '$symbol${m.toStringAsFixed(m % 1 == 0 ? 0 : 1)}M';
        } else if (amount >= 1000) {
          final k = amount / 1000;
          return '$symbol${k.toStringAsFixed(k % 1 == 0 ? 0 : 1)}k';
        }
        return '$symbol${amount.toStringAsFixed(0)}';
      } else {
        if (amount >= 1000000) {
          final m = amount / 1000000;
          return '$symbol${m.toStringAsFixed(m % 1 == 0 ? 0 : 1)}M';
        } else if (amount >= 1000) {
          final k = amount / 1000;
          return '$symbol${k.toStringAsFixed(k % 1 == 0 ? 0 : 1)}k';
        }
        return '$symbol${amount.toStringAsFixed(amount % 1 == 0 ? 0 : 2)}';
      }
    }

    if (isZeroDec) {
      final formatter = NumberFormat('#,###', 'id_ID');
      return '$symbol${formatter.format(amount.round())}';
    } else {
      final formatter = NumberFormat('#,##0.00', 'en_US');
      // If integer value, avoid trailing .00 if desired
      if (amount % 1 == 0) {
        final intFormatter = NumberFormat('#,##0', 'en_US');
        return '$symbol${intFormatter.format(amount.toInt())}';
      }
      return '$symbol${formatter.format(amount)}';
    }
  }

  /// Formats nominal pill label.
  /// e.g. IDR: "50.000", USD: "50" or "50.00".
  static String formatNominalPill(double amount, String currencyCode) {
    final code = currencyCode.toUpperCase().trim();
    if (isZeroDecimal(code)) {
      final formatter = NumberFormat('#,###', 'id_ID');
      return formatter.format(amount.round());
    } else {
      if (amount % 1 == 0) {
        return amount.toInt().toString();
      }
      return amount.toStringAsFixed(2);
    }
  }

  /// Returns 4 preset range chips matching user specification:
  /// Tier 1: < Low (e.g. < Rp 50.000)
  /// Tier 2: Low - Mid (e.g. Rp 50.000 - Rp 250.000)
  /// Tier 3: Mid - High (e.g. Rp 250.000 - Rp 1.000.000)
  /// Tier 4: > High (e.g. > Rp 1.000.000)
  static List<CurrencyRangePreset> getPresetRanges(String currencyCode) {
    final code = currencyCode.toUpperCase().trim();
    final sym = getSymbol(code);

    switch (code) {
      case 'IDR':
      case 'VND':
        return [
          CurrencyRangePreset(
            label: '< $sym 50.000',
            shortLabel: '< 50k',
            min: null,
            max: 50000,
          ),
          CurrencyRangePreset(
            label: '$sym 50.000 - $sym 250.000',
            shortLabel: '50k - 250k',
            min: 50000,
            max: 250000,
          ),
          CurrencyRangePreset(
            label: '$sym 250.000 - $sym 1.000.000',
            shortLabel: '250k - 1M',
            min: 250000,
            max: 1000000,
          ),
          CurrencyRangePreset(
            label: '> $sym 1.000.000',
            shortLabel: '> 1M',
            min: 1000000,
            max: null,
          ),
        ];

      case 'USD':
      case 'EUR':
        return [
          CurrencyRangePreset(
            label: '< $sym 5',
            shortLabel: '< $sym 5',
            min: null,
            max: 5,
          ),
          CurrencyRangePreset(
            label: '$sym 5 - $sym 25',
            shortLabel: '$sym 5 - 25',
            min: 5,
            max: 25,
          ),
          CurrencyRangePreset(
            label: '$sym 25 - $sym 100',
            shortLabel: '$sym 25 - 100',
            min: 25,
            max: 100,
          ),
          CurrencyRangePreset(
            label: '> $sym 100',
            shortLabel: '> $sym 100',
            min: 100,
            max: null,
          ),
        ];

      case 'GBP':
        return [
          CurrencyRangePreset(
            label: '< £ 5',
            shortLabel: '< £ 5',
            min: null,
            max: 5,
          ),
          CurrencyRangePreset(
            label: '£ 5 - £ 20',
            shortLabel: '£ 5 - 20',
            min: 5,
            max: 20,
          ),
          CurrencyRangePreset(
            label: '£ 20 - £ 80',
            shortLabel: '£ 20 - 80',
            min: 20,
            max: 80,
          ),
          CurrencyRangePreset(
            label: '> £ 80',
            shortLabel: '> £ 80',
            min: 80,
            max: null,
          ),
        ];

      case 'SGD':
      case 'AUD':
      case 'CAD':
      case 'NZD':
        return [
          CurrencyRangePreset(
            label: '< $sym 10',
            shortLabel: '< $sym 10',
            min: null,
            max: 10,
          ),
          CurrencyRangePreset(
            label: '$sym 10 - $sym 50',
            shortLabel: '$sym 10 - 50',
            min: 10,
            max: 50,
          ),
          CurrencyRangePreset(
            label: '$sym 50 - $sym 200',
            shortLabel: '$sym 50 - 200',
            min: 50,
            max: 200,
          ),
          CurrencyRangePreset(
            label: '> $sym 200',
            shortLabel: '> $sym 200',
            min: 200,
            max: null,
          ),
        ];

      case 'MYR':
        return [
          CurrencyRangePreset(
            label: '< RM 15',
            shortLabel: '< RM 15',
            min: null,
            max: 15,
          ),
          CurrencyRangePreset(
            label: 'RM 15 - RM 75',
            shortLabel: 'RM 15 - 75',
            min: 15,
            max: 75,
          ),
          CurrencyRangePreset(
            label: 'RM 75 - RM 300',
            shortLabel: 'RM 75 - 300',
            min: 75,
            max: 300,
          ),
          CurrencyRangePreset(
            label: '> RM 300',
            shortLabel: '> RM 300',
            min: 300,
            max: null,
          ),
        ];

      case 'JPY':
        return [
          CurrencyRangePreset(
            label: '< ¥ 500',
            shortLabel: '< ¥ 500',
            min: null,
            max: 500,
          ),
          CurrencyRangePreset(
            label: '¥ 500 - ¥ 2,500',
            shortLabel: '¥ 500 - 2.5k',
            min: 500,
            max: 2500,
          ),
          CurrencyRangePreset(
            label: '¥ 2,500 - ¥ 10,000',
            shortLabel: '¥ 2.5k - 10k',
            min: 2500,
            max: 10000,
          ),
          CurrencyRangePreset(
            label: '> ¥ 10,000',
            shortLabel: '> ¥ 10k',
            min: 10000,
            max: null,
          ),
        ];

      case 'KRW':
        return [
          CurrencyRangePreset(
            label: '< ₩ 5,000',
            shortLabel: '< ₩ 5k',
            min: null,
            max: 5000,
          ),
          CurrencyRangePreset(
            label: '₩ 5,000 - ₩ 25,000',
            shortLabel: '₩ 5k - 25k',
            min: 5000,
            max: 25000,
          ),
          CurrencyRangePreset(
            label: '₩ 25,000 - ₩ 100,000',
            shortLabel: '₩ 25k - 100k',
            min: 25000,
            max: 100000,
          ),
          CurrencyRangePreset(
            label: '> ₩ 100,000',
            shortLabel: '> ₩ 100k',
            min: 10000,
            max: null,
          ),
        ];

      default:
        // Scaled fallback using clean tiers
        return [
          CurrencyRangePreset(
            label: '< $sym 10',
            shortLabel: '< 10',
            min: null,
            max: 10,
          ),
          CurrencyRangePreset(
            label: '$sym 10 - $sym 50',
            shortLabel: '10 - 50',
            min: 10,
            max: 50,
          ),
          CurrencyRangePreset(
            label: '$sym 50 - $sym 200',
            shortLabel: '50 - 200',
            min: 50,
            max: 200,
          ),
          CurrencyRangePreset(
            label: '> $sym 200',
            shortLabel: '> 200',
            min: 200,
            max: null,
          ),
        ];
    }
  }

  /// Returns recommended quick nominal pills when inserting transactions.
  /// e.g. IDR: 50.000, 100.000, 200.000, 500.000, 1.000.000
  /// USD: 5, 10, 20, 50, 100, 200
  static List<double> getNominalPills(String currencyCode) {
    final code = currencyCode.toUpperCase().trim();
    switch (code) {
      case 'IDR':
      case 'VND':
        return [20000, 50000, 100000, 200000, 500000, 1000000];

      case 'USD':
      case 'EUR':
      case 'GBP':
      case 'CHF':
        return [5, 10, 20, 50, 100, 200];

      case 'SGD':
      case 'AUD':
      case 'CAD':
      case 'NZD':
      case 'MYR':
        return [10, 20, 50, 100, 200, 500];

      case 'JPY':
        return [500, 1000, 2000, 5000, 10000, 20000];

      case 'KRW':
        return [5000, 10000, 20000, 50000, 100000, 200000];

      case 'THB':
      case 'PHP':
        return [50, 100, 200, 500, 1000, 2000];

      default:
        return [10, 20, 50, 100, 200, 500];
    }
  }

  /// Returns slider range (min, max, step) for interactive RangeSliders.
  static ({double min, double max, int divisions}) getSliderConfig(String currencyCode) {
    final code = currencyCode.toUpperCase().trim();
    switch (code) {
      case 'IDR':
      case 'VND':
        return (min: 0.0, max: 2000000.0, divisions: 40); // 50k steps up to 2M
      case 'USD':
      case 'EUR':
      case 'GBP':
      case 'CHF':
        return (min: 0.0, max: 200.0, divisions: 40); // $5 steps up to $200
      case 'SGD':
      case 'AUD':
      case 'CAD':
      case 'NZD':
      case 'MYR':
        return (min: 0.0, max: 500.0, divisions: 50); // $10 steps up to $500
      case 'JPY':
        return (min: 0.0, max: 20000.0, divisions: 40); // ¥500 steps up to ¥20k
      case 'KRW':
        return (min: 0.0, max: 200000.0, divisions: 40); // ₩5k steps up to ₩200k
      default:
        return (min: 0.0, max: 500.0, divisions: 50);
    }
  }
}
