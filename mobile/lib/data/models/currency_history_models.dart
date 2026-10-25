import 'dart:math' as math;

/// Timeframe options for currency historical charts and trend metrics
enum CurrencyTimeframe {
  day('1D', '24 Hours', 1, 24),
  week('1W', '7 Days', 7, 7),
  month('1M', '30 Days', 30, 30),
  year('1Y', '1 Year', 365, 52);

  final String label;
  final String title;
  final int days;
  final int dataPoints;

  const CurrencyTimeframe(this.label, this.title, this.days, this.dataPoints);
}

/// Single data point in a currency historical time series
class CurrencyHistoryPoint {
  final DateTime date;
  final double rate;
  final double? overlayRate;

  const CurrencyHistoryPoint({
    required this.date,
    required this.rate,
    this.overlayRate,
  });

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'rate': rate,
    if (overlayRate != null) 'overlayRate': overlayRate,
  };

  factory CurrencyHistoryPoint.fromJson(Map<String, dynamic> json) =>
      CurrencyHistoryPoint(
        date: DateTime.parse(json['date'] as String),
        rate: (json['rate'] as num).toDouble(),
        overlayRate: (json['overlayRate'] as num?)?.toDouble(),
      );
}

/// Volatility risk tier classification
enum VolatilityLevel {
  low('Low Volatility', 'Minimal fluctuations; highly stable.', 0.005),
  moderate('Moderate Volatility', 'Standard market movement and seasonal drift.', 0.015),
  high('High Volatility', 'Elevated price swings; trade with caution.', double.infinity);

  final String label;
  final String description;
  final double threshold;

  const VolatilityLevel(this.label, this.description, this.threshold);

  static VolatilityLevel fromPercent(double percent) {
    final abs = percent.abs();
    if (abs < 0.005) return VolatilityLevel.low;
    if (abs < 0.018) return VolatilityLevel.moderate;
    return VolatilityLevel.high;
  }
}

/// Directional movement of the exchange rate over the evaluated window
enum TrendDirection {
  bullish('Appreciating', 'Exchange rate is gaining value against the base currency.'),
  bearish('Depreciating', 'Exchange rate is losing value against the base currency.'),
  neutral('Sideways', 'Exchange rate is consolidating within a tight range.');

  final String label;
  final String description;

  const TrendDirection(this.label, this.description);
}

/// Comprehensive trend analysis and statistical volatility metrics
class CurrencyTrendAnalysis {
  final double currentRate;
  final double changeDay;
  final double changeWeek;
  final double changeMonth;
  final double minRate;
  final double maxRate;
  final double averageRate;
  final double volatilityPercent;
  final VolatilityLevel volatilityLevel;
  final TrendDirection trendDirection;
  final double sma7;
  final double sma30;
  final String summaryInsight;

  const CurrencyTrendAnalysis({
    required this.currentRate,
    required this.changeDay,
    required this.changeWeek,
    required this.changeMonth,
    required this.minRate,
    required this.maxRate,
    required this.averageRate,
    required this.volatilityPercent,
    required this.volatilityLevel,
    required this.trendDirection,
    required this.sma7,
    required this.sma30,
    required this.summaryInsight,
  });

  /// Factory evaluator that computes trend metrics and statistical indicators from a time series
  factory CurrencyTrendAnalysis.compute({
    required String base,
    required String target,
    required List<CurrencyHistoryPoint> history,
    required double currentSpotRate,
  }) {
    if (history.isEmpty) {
      return CurrencyTrendAnalysis(
        currentRate: currentSpotRate,
        changeDay: 0.0,
        changeWeek: 0.0,
        changeMonth: 0.0,
        minRate: currentSpotRate,
        maxRate: currentSpotRate,
        averageRate: currentSpotRate,
        volatilityPercent: 0.0,
        volatilityLevel: VolatilityLevel.low,
        trendDirection: TrendDirection.neutral,
        sma7: currentSpotRate,
        sma30: currentSpotRate,
        summaryInsight: 'Insufficient data points to compute trend metrics.',
      );
    }

    final rates = history.map((h) => h.rate).toList();
    final effectiveCurrent = currentSpotRate > 0 ? currentSpotRate : rates.last;

    // Minimum, Maximum, and Average
    double minRate = rates.first;
    double maxRate = rates.first;
    double sum = 0.0;
    for (final r in rates) {
      if (r < minRate) minRate = r;
      if (r > maxRate) maxRate = r;
      sum += r;
    }
    final avgRate = sum / rates.length;

    // Changes: Day, Week, Month
    final dayPoint = rates.length >= 2 ? rates[rates.length - 2] : rates.first;
    final weekIndex = math.max(0, rates.length - 7);
    final weekPoint = rates[weekIndex];
    final monthIndex = math.max(0, rates.length - 30);
    final monthPoint = rates[monthIndex];

    final changeDay = dayPoint > 0 ? ((effectiveCurrent - dayPoint) / dayPoint) * 100 : 0.0;
    final changeWeek = weekPoint > 0 ? ((effectiveCurrent - weekPoint) / weekPoint) * 100 : 0.0;
    final changeMonth = monthPoint > 0 ? ((effectiveCurrent - monthPoint) / monthPoint) * 100 : 0.0;

    // Simple Moving Averages: SMA 7 and SMA 30
    final last7 = rates.sublist(math.max(0, rates.length - 7));
    final sma7 = last7.reduce((a, b) => a + b) / last7.length;

    final last30 = rates.sublist(math.max(0, rates.length - 30));
    final sma30 = last30.reduce((a, b) => a + b) / last30.length;

    // Volatility: Standard deviation / Mean
    double varianceSum = 0.0;
    for (final r in rates) {
      final diff = r - avgRate;
      varianceSum += diff * diff;
    }
    final stdDev = math.sqrt(varianceSum / rates.length);
    final volatilityPercent = avgRate > 0 ? (stdDev / avgRate) : 0.0;
    final volatilityLevel = VolatilityLevel.fromPercent(volatilityPercent);

    // Trend Direction based on 7-day trajectory and SMA cross
    TrendDirection trend;
    if (changeWeek > 0.35 || effectiveCurrent > sma7 * 1.002) {
      trend = TrendDirection.bullish;
    } else if (changeWeek < -0.35 || effectiveCurrent < sma7 * 0.998) {
      trend = TrendDirection.bearish;
    } else {
      trend = TrendDirection.neutral;
    }

    // Generated human financial insight
    final formattedChange = '${changeWeek >= 0 ? '+' : ''}${changeWeek.toStringAsFixed(2)}%';
    String insight;
    if (trend == TrendDirection.bullish) {
      insight = '$target is strengthening against $base ($formattedChange over 7 days). Volatility is ${volatilityLevel.label.toLowerCase()}. Suitable window for locking in conversions.';
    } else if (trend == TrendDirection.bearish) {
      insight = '$target has softened against $base ($formattedChange over 7 days). Volatility is ${volatilityLevel.label.toLowerCase()}. Consider monitoring for support levels before transferring.';
    } else {
      insight = '$target / $base remains stable and range-bound ($formattedChange this week) with low deviation. Safe baseline for recurring obligations.';
    }

    return CurrencyTrendAnalysis(
      currentRate: effectiveCurrent,
      changeDay: changeDay,
      changeWeek: changeWeek,
      changeMonth: changeMonth,
      minRate: minRate,
      maxRate: maxRate,
      averageRate: avgRate,
      volatilityPercent: volatilityPercent * 100,
      volatilityLevel: volatilityLevel,
      trendDirection: trend,
      sma7: sma7,
      sma30: sma30,
      summaryInsight: insight,
    );
  }
}

/// Result of auto-detecting the user's primary/smart base currency
class SmartBaseCurrencyResult {
  final String currency;
  final String source;
  final String description;

  const SmartBaseCurrencyResult({
    required this.currency,
    required this.source,
    required this.description,
  });
}
