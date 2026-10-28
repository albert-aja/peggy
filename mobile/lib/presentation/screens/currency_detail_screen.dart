import 'package:peggy/domain/services/peep_shield_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:peggy/data/models/currency_history_models.dart';
import 'package:peggy/data/models/exchange_rate_data.dart';
import 'package:peggy/domain/services/currency_exchange_service.dart';
import 'package:peggy/presentation/widgets/currency_historical_chart.dart';

/// Detailed view for a specific currency pair showing historical rate chart,
/// % change over Day/Week/Month, multi-currency overlay comparison,
/// and statistical trend & volatility indicators.
class CurrencyDetailScreen extends StatefulWidget {
  final String currencyCode;
  final String baseCurrency;

  const CurrencyDetailScreen({
    super.key,
    required this.currencyCode,
    this.baseCurrency = 'IDR',
  });

  @override
  State<CurrencyDetailScreen> createState() => _CurrencyDetailScreenState();
}

class _CurrencyDetailScreenState extends State<CurrencyDetailScreen> {
  final CurrencyExchangeService _exchangeService = CurrencyExchangeService();

  late String _targetCurrency;
  late String _baseCurrency;
  CurrencyTimeframe _selectedTimeframe = CurrencyTimeframe.week;
  String? _overlayCurrency;

  bool _isLoading = true;
  bool _isFavorite = false;

  List<CurrencyHistoryPoint> _historyPoints = [];
  CurrencyTrendAnalysis? _trendAnalysis;
  ExchangeRateData? _ratesData;

  @override
  void initState() {
    super.initState();
    _targetCurrency = widget.currencyCode.toUpperCase();
    _baseCurrency = widget.baseCurrency.toUpperCase();

    _checkFavorite();
    _loadData();
  }

  Future<void> _checkFavorite() async {
    final fav = await _exchangeService.isFavorite(_targetCurrency);
    if (mounted) {
      setState(() => _isFavorite = fav);
    }
  }

  Future<void> _toggleFavorite() async {
    final isFav = await _exchangeService.toggleFavorite(_targetCurrency);
    if (mounted) {
      setState(() => _isFavorite = isFav);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isFav
                ? 'Pinned $_targetCurrency to your watchlist'
                : 'Removed $_targetCurrency from watchlist',
          ),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    final rates = await _exchangeService.getRates();
    final history = await _exchangeService.getHistoricalRates(
      base: _baseCurrency,
      target: _targetCurrency,
      timeframe: _selectedTimeframe,
      overlayCurrency: _overlayCurrency,
    );
    final spotRate = rates.getRate(_baseCurrency, _targetCurrency);
    final trend = CurrencyTrendAnalysis.compute(
      base: _baseCurrency,
      target: _targetCurrency,
      history: history,
      currentSpotRate: spotRate,
    );

    if (mounted) {
      setState(() {
        _ratesData = rates;
        _historyPoints = history;
        _trendAnalysis = trend;
        _isLoading = false;
      });
    }
  }

  void _swapPair() {
    setState(() {
      final temp = _baseCurrency;
      _baseCurrency = _targetCurrency;
      _targetCurrency = temp;
      if (_overlayCurrency == _targetCurrency || _overlayCurrency == _baseCurrency) {
        _overlayCurrency = null;
      }
    });
    _checkFavorite();
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final targetInfo = _exchangeService.getCurrencyInfo(_targetCurrency);
    final baseInfo = _exchangeService.getCurrencyInfo(_baseCurrency);

    final currentRate = _ratesData?.getRate(_baseCurrency, _targetCurrency) ??
        _exchangeService.getExchangeRate(_baseCurrency, _targetCurrency);
    final inverseRate = currentRate > 0 ? (1.0 / currentRate) : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: Text('${targetInfo.flag} $_targetCurrency / ${baseInfo.flag} $_baseCurrency'),
        actions: [
          IconButton(
            icon: Icon(
              _isFavorite ? Icons.star : Icons.star_border,
              color: _isFavorite ? Colors.amber : null,
            ),
            tooltip: _isFavorite ? 'Remove from Watchlist' : 'Add to Watchlist',
            onPressed: _toggleFavorite,
          ),
          IconButton(
            icon: const Icon(Icons.swap_horiz),
            tooltip: 'Invert Pair',
            onPressed: _swapPair,
          ),
        ],
      ),
      body: _isLoading && _historyPoints.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Hero Spot Rate Card
                    _buildHeroRateCard(targetInfo, baseInfo, currentRate, inverseRate),
                    const SizedBox(height: 16),

                    // 2. Timeframe & Multi-Currency Overlay Controls
                    _buildTimeframeSelector(),
                    const SizedBox(height: 12),
                    _buildOverlaySelector(),
                    const SizedBox(height: 14),

                    // 3. Interactive Historical Line Chart
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Historical Performance (${_selectedTimeframe.label})',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                                if (_overlayCurrency != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: Colors.amber.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'Comparing vs $_overlayCurrency (% change)',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.amber.shade900,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            CurrencyHistoricalChart(
                              points: _historyPoints,
                              baseCurrency: _baseCurrency,
                              targetCurrency: _targetCurrency,
                              overlayCurrency: _overlayCurrency,
                              timeframe: _selectedTimeframe,
                              primaryColor: theme.primaryColor,
                              overlayColor: Colors.amber.shade700,
                              height: 220,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 4. % Change Breakdown Cards (Day, Week, Month)
                    _buildChangeCards(),
                    const SizedBox(height: 16),

                    // 5. Statistical Trend & Volatility Indicator Card
                    if (_trendAnalysis != null) _buildTrendAnalysisCard(_trendAnalysis!),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: ElevatedButton.icon(
            icon: const Icon(Icons.calculate_outlined),
            label: Text('Convert $_targetCurrency to $_baseCurrency'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () {
              Navigator.pop(context, {'from': _targetCurrency, 'to': _baseCurrency});
            },
          ),
        ),
      ),
    );
  }

  // ================= 1. HERO RATE CARD =================

  Widget _buildHeroRateCard(
    CurrencyInfo targetInfo,
    CurrencyInfo baseInfo,
    double rate,
    double inverseRate,
  ) {
    final theme = Theme.of(context);
    final changeWeek = _trendAnalysis?.changeWeek ?? 0.0;
    final isPositive = changeWeek >= 0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.primaryColor.withValues(alpha: 0.12),
            theme.primaryColor.withValues(alpha: 0.04),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.primaryColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(targetInfo.flag, style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 8),
                  Text(
                    targetInfo.name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
              // % Change pill over active timeframe
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (isPositive ? Colors.green : Colors.red).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isPositive ? Icons.trending_up : Icons.trending_down,
                      size: 14,
                      color: isPositive ? Colors.green.shade700 : Colors.red.shade700,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${isPositive ? '+' : ''}${changeWeek.toStringAsFixed(2)}% (7D)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isPositive ? Colors.green.shade700 : Colors.red.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Spot exchange rate
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '1 ${targetInfo.code} = ',
                style: const TextStyle(fontSize: 16, color: Colors.grey, fontWeight: FontWeight.w600),
              ),
              Expanded(
                child: Text(
                  '${_formatRate(rate)} ${baseInfo.code}',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: theme.primaryColor,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Inverse rate & last updated
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '1 ${baseInfo.code} = ${_formatRate(inverseRate)} ${targetInfo.code}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              Text(
                _ratesData != null
                    ? 'Updated ${DateFormat('HH:mm').format(_ratesData!.lastUpdated)}'
                    : 'Live Feed',
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ================= 2. TIMEFRAME & OVERLAY SELECTORS =================

  Widget _buildTimeframeSelector() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: CurrencyTimeframe.values.map((tf) {
          final isSelected = _selectedTimeframe == tf;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(tf.label),
              selected: isSelected,
              onSelected: (val) {
                if (val && _selectedTimeframe != tf) {
                  setState(() => _selectedTimeframe = tf);
                  _loadData();
                }
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildOverlaySelector() {
    final availableOverlayCurrencies = CurrencyExchangeService.supportedCurrencies
        .where((c) => c.code != _targetCurrency && c.code != _baseCurrency)
        .toList();

    return Row(
      children: [
        const Icon(Icons.layers_outlined, size: 16, color: Colors.grey),
        const SizedBox(width: 6),
        const Text(
          'Compare Overlay: ',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey),
        ),
        const SizedBox(width: 8),
        DropdownButtonHideUnderline(
          child: DropdownButton<String?>(
            value: _overlayCurrency,
            hint: const Text('None (Single Currency)', style: TextStyle(fontSize: 12)),
            isDense: true,
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('None (Single)', style: TextStyle(fontSize: 12)),
              ),
              ...availableOverlayCurrencies.map((c) {
                return DropdownMenuItem<String?>(
                  value: c.code,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(c.flag),
                      const SizedBox(width: 6),
                      Text('${c.code} (${c.name})', style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                );
              }),
            ],
            onChanged: (val) {
              setState(() => _overlayCurrency = val);
              _loadData();
            },
          ),
        ),
      ],
    );
  }

  // ================= 3. % CHANGE METRICS (D / W / M) =================

  Widget _buildChangeCards() {
    if (_trendAnalysis == null) return const SizedBox.shrink();

    return Row(
      children: [
        Expanded(
          child: _buildMetricTile(
            title: '1 Day (24h)',
            percent: _trendAnalysis!.changeDay,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildMetricTile(
            title: '1 Week (7d)',
            percent: _trendAnalysis!.changeWeek,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildMetricTile(
            title: '1 Month (30d)',
            percent: _trendAnalysis!.changeMonth,
          ),
        ),
      ],
    );
  }

  Widget _buildMetricTile({
    required String title,
    required double percent,
  }) {
    final isPos = percent >= 0;
    final color = isPos ? Colors.green.shade700 : Colors.red.shade700;
    final bg = (isPos ? Colors.green : Colors.red).withValues(alpha: 0.1);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 10, color: Colors.grey.shade700)),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                isPos ? Icons.arrow_upward : Icons.arrow_downward,
                size: 14,
                color: color,
              ),
              const SizedBox(width: 2),
              Expanded(
                child: Text(
                  '${isPos ? '+' : ''}${percent.toStringAsFixed(2)}%',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ================= 4. TREND ANALYSIS & VOLATILITY =================

  Widget _buildTrendAnalysisCard(CurrencyTrendAnalysis trend) {
    final volColor = switch (trend.volatilityLevel) {
      VolatilityLevel.low => Colors.green,
      VolatilityLevel.moderate => Colors.orange,
      VolatilityLevel.high => Colors.red,
    };

    final trendIcon = switch (trend.trendDirection) {
      TrendDirection.bullish => Icons.trending_up,
      TrendDirection.bearish => Icons.trending_down,
      TrendDirection.neutral => Icons.trending_flat,
    };

    final trendColor = switch (trend.trendDirection) {
      TrendDirection.bullish => Colors.green,
      TrendDirection.bearish => Colors.red,
      TrendDirection.neutral => Colors.blueGrey,
    };

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.analytics_outlined, size: 20),
                SizedBox(width: 8),
                Text(
                  'Trend Analysis & Volatility Indicator',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Volatility Gauge & Trend Momentum
            Row(
              children: [
                // Volatility Indicator
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: volColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: volColor.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.shield_outlined, size: 14, color: volColor),
                            const SizedBox(width: 4),
                            Text(
                              trend.volatilityLevel.label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: volColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Deviation: ${trend.volatilityPercent.toStringAsFixed(2)}%',
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // Trend Direction Indicator
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: trendColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: trendColor.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(trendIcon, size: 14, color: trendColor),
                            const SizedBox(width: 4),
                            Text(
                              trend.trendDirection.label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: trendColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'SMA7: ${_formatRate(trend.sma7)}',
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // High / Low Range Bar
            _buildRangeBar(trend),
            const SizedBox(height: 16),

            // Peggy Smart Financial Diagnostic Insight Box
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.withValues(alpha: 0.2)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lightbulb_outline, size: 18, color: Colors.blue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Peggy Currency Diagnostic',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.blue),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          trend.summaryInsight,
                          style: const TextStyle(fontSize: 11, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRangeBar(CurrencyTrendAnalysis trend) {
    final range = (trend.maxRate - trend.minRate == 0) ? 1.0 : (trend.maxRate - trend.minRate);
    final ratio = ((trend.currentRate - trend.minRate) / range).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Period Low: ${_formatRate(trend.minRate)}',
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
            Text(
              'Period High: ${_formatRate(trend.maxRate)}',
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            return Stack(
              alignment: Alignment.centerLeft,
              children: [
                // Base background track
                Container(
                  height: 6,
                  width: w,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                // Indicator pip
                Positioned(
                  left: (w - 12) * ratio,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Theme.of(context).primaryColor.withValues(alpha: 0.4),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  String _formatRate(double rate) {
    if (rate >= 1000) {
      return PeepMask.fmt(NumberFormat('#,##0.##'), rate);
    } else if (rate >= 1) {
      return rate.toStringAsFixed(4);
    } else if (rate >= 0.0001) {
      return rate.toStringAsFixed(6);
    } else {
      return rate.toStringAsPrecision(4);
    }
  }
}
