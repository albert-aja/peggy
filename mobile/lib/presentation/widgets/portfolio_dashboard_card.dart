import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:peggy/data/models/investment_models.dart';
import 'package:peggy/domain/services/investment_portfolio_service.dart';
import 'package:peggy/presentation/screens/investment_portfolio_screen.dart';
import 'package:peggy/presentation/widgets/investment_sparkline.dart';

/// Interactive dashboard card displaying live portfolio valuation, daily performance,
/// and mini ticker quotes with direct navigation into the full investment terminal.
class PortfolioDashboardCard extends StatefulWidget {
  final PortfolioSummary? initialSummary;
  final List<InvestmentHolding>? initialHoldings;
  final Map<String, AssetPriceQuote>? initialQuotes;

  const PortfolioDashboardCard({
    super.key,
    this.initialSummary,
    this.initialHoldings,
    this.initialQuotes,
  });

  @override
  State<PortfolioDashboardCard> createState() => _PortfolioDashboardCardState();
}

class _PortfolioDashboardCardState extends State<PortfolioDashboardCard> {
  final InvestmentPortfolioService _service = InvestmentPortfolioService();
  PortfolioSummary? _summary;
  List<InvestmentHolding> _topHoldings = [];
  Map<String, AssetPriceQuote> _quotes = {};
  bool _isLoading = true;

  final NumberFormat _currencyFmt = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    if (widget.initialSummary != null) {
      _summary = widget.initialSummary;
      _topHoldings = widget.initialHoldings ?? [];
      _quotes = widget.initialQuotes ?? {};
      _isLoading = false;
    } else {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    await _service.seedDemoDataIfEmpty();
    final holdings = await _service.getHoldings();
    final symbols = holdings.map((h) => h.symbol).toList();
    final quotes = _service.getQuotesForSymbols(symbols);
    final summary = _service.calculateSummary(holdings, quotes);

    if (mounted) {
      setState(() {
        _summary = summary;
        _topHoldings = holdings.take(3).toList();
        _quotes = quotes;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SizedBox.shrink();
    }

    final s = _summary ??
        const PortfolioSummary(
          totalValueIdr: 0,
          totalInvestedIdr: 0,
          totalUnrealizedPnLIdr: 0,
          totalReturnPct: 0,
          dailyChangeIdr: 0,
          dailyChangePct: 0,
          allocationByType: {},
          allocationPctByType: {},
          holdingsCount: 0,
        );

    final isProfitable = s.isProfitable;
    final isDailyPositive = s.isDailyPositive;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.18),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const InvestmentPortfolioScreen()),
            ).then((_) => _loadData());
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: const Color(0xFF3B82F6).withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.candlestick_chart_rounded, color: Color(0xFF3B82F6), size: 16),
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Stock & Crypto Portfolio',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: isDailyPositive
                                ? const Color(0xFF10B981).withOpacity(0.15)
                                : const Color(0xFFEF4444).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '24h: ${isDailyPositive ? '+' : ''}${s.dailyChangePct.toStringAsFixed(1)}%',
                            style: TextStyle(
                              color: isDailyPositive ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.chevron_right_rounded, color: Colors.white38, size: 18),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // NAV and Return
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        _currencyFmt.format(s.totalValueIdr),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      children: [
                        Icon(
                          isProfitable ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                          color: isProfitable ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                          size: 15,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${isProfitable ? '+' : ''}${s.totalReturnPct.toStringAsFixed(1)}% total',
                          style: TextStyle(
                            color: isProfitable ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // Mini Holdings Row Preview
                if (_topHoldings.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Divider(color: Colors.white10, height: 1),
                  const SizedBox(height: 10),
                  Row(
                    children: _topHoldings.map((h) {
                      final q = _quotes[h.symbol] ??
                          AssetPriceQuote(
                            symbol: h.symbol,
                            name: h.name,
                            assetType: h.assetType,
                            currentPrice: h.avgBuyPrice,
                            change24hPct: 0,
                            change24hAmount: 0,
                            high24h: h.avgBuyPrice,
                            low24h: h.avgBuyPrice,
                            currency: h.currency,
                            sparkline: [h.avgBuyPrice, h.avgBuyPrice],
                            lastUpdated: DateTime.now(),
                          );

                      final isPos = q.isPositiveChange;
                      return Expanded(
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white10),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    h.symbol,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                  Text(
                                    '${isPos ? '+' : ''}${q.change24hPct.toStringAsFixed(1)}%',
                                    style: TextStyle(
                                      color: isPos ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Center(
                                child: InvestmentSparkline(
                                  data: q.sparkline,
                                  isPositive: isPos,
                                  height: 18,
                                  width: 55,
                                  fillGradient: false,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
