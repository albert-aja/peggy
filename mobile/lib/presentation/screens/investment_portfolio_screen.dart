import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:peggy/data/models/investment_models.dart';
import 'package:peggy/domain/services/investment_portfolio_service.dart';
import 'package:peggy/presentation/widgets/add_watchlist_modal.dart';
import 'package:peggy/presentation/widgets/holding_detail_sheet.dart';
import 'package:peggy/presentation/widgets/holding_transaction_form_sheet.dart';
import 'package:peggy/presentation/widgets/investment_sparkline.dart';

/// Screen managing multi-asset investment holdings, live watchlists with target price alerts,
/// and diversification analytics.
class InvestmentPortfolioScreen extends StatefulWidget {
  final int initialTabIndex;
  final List<InvestmentHolding>? initialHoldings;
  final List<WatchlistItem>? initialWatchlist;
  final Map<String, AssetPriceQuote>? initialQuotes;
  final PortfolioSummary? initialSummary;

  const InvestmentPortfolioScreen({
    super.key,
    this.initialTabIndex = 0,
    this.initialHoldings,
    this.initialWatchlist,
    this.initialQuotes,
    this.initialSummary,
  });

  @override
  State<InvestmentPortfolioScreen> createState() => _InvestmentPortfolioScreenState();
}

class _InvestmentPortfolioScreenState extends State<InvestmentPortfolioScreen>
    with SingleTickerProviderStateMixin {
  final InvestmentPortfolioService _service = InvestmentPortfolioService();
  late TabController _tabController;

  List<InvestmentHolding> _holdings = [];
  List<WatchlistItem> _watchlist = [];
  Map<String, AssetPriceQuote> _quotes = {};
  PortfolioSummary _summary = const PortfolioSummary(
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

  bool _isLoading = true;
  AssetType? _selectedCategoryFilter;
  String _sortOption = 'value_desc'; // 'value_desc', 'pnl_desc', 'alpha'

  final NumberFormat _idrFormatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  final NumberFormat _usdFormatter = NumberFormat.currency(
    locale: 'en_US',
    symbol: r'$',
    decimalDigits: 2,
  );

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTabIndex,
    );

    if (widget.initialHoldings != null) {
      _holdings = widget.initialHoldings!;
      _watchlist = widget.initialWatchlist ?? [];
      final symbols = <String>{
        ..._holdings.map((h) => h.symbol),
        ..._watchlist.map((w) => w.symbol),
      }.toList();
      _quotes = widget.initialQuotes ?? _service.getQuotesForSymbols(symbols);
      _summary = widget.initialSummary ?? _service.calculateSummary(_holdings, _quotes);
      _isLoading = false;
    } else {
      _loadPortfolioData();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadPortfolioData({bool refreshDemo = false}) async {
    setState(() => _isLoading = true);

    await _service.seedDemoDataIfEmpty();

    final holdings = await _service.getHoldings();
    final watchlist = await _service.getWatchlist();

    // Gather all distinct symbols for quote fetching
    final symbols = <String>{
      ...holdings.map((h) => h.symbol),
      ...watchlist.map((w) => w.symbol),
    }.toList();

    final quotes = _service.getQuotesForSymbols(symbols);
    final summary = _service.calculateSummary(holdings, quotes);

    // Evaluate price alerts
    await _service.checkPriceAlerts(watchlist, quotes);
    final refreshedWatchlist = await _service.getWatchlist();

    if (mounted) {
      setState(() {
        _holdings = holdings;
        _watchlist = refreshedWatchlist;
        _quotes = quotes;
        _summary = summary;
        _isLoading = false;
      });
    }
  }

  Future<void> _openAddHoldingSheet() async {
    HapticFeedback.lightImpact();
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const HoldingTransactionFormSheet(),
    );

    if (result == true) {
      _loadPortfolioData();
    }
  }

  Future<void> _openAddWatchlistSheet() async {
    HapticFeedback.lightImpact();
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AddWatchlistModal(),
    );

    if (result == true) {
      _loadPortfolioData();
    }
  }

  Future<void> _openHoldingDetail(InvestmentHolding holding) async {
    HapticFeedback.selectionClick();
    final quote = _quotes[holding.symbol] ??
        AssetPriceQuote(
          symbol: holding.symbol,
          name: holding.name,
          assetType: holding.assetType,
          currentPrice: holding.avgBuyPrice,
          change24hPct: 0,
          change24hAmount: 0,
          high24h: holding.avgBuyPrice,
          low24h: holding.avgBuyPrice,
          currency: holding.currency,
          sparkline: [holding.avgBuyPrice, holding.avgBuyPrice],
          lastUpdated: DateTime.now(),
        );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => HoldingDetailSheet(
        holding: holding,
        quote: quote,
        onHoldingChanged: _loadPortfolioData,
      ),
    );
  }

  List<InvestmentHolding> get _filteredHoldings {
    var list = List<InvestmentHolding>.from(_holdings);

    if (_selectedCategoryFilter != null) {
      list = list.where((h) => h.assetType == _selectedCategoryFilter).toList();
    }

    switch (_sortOption) {
      case 'value_desc':
        list.sort((a, b) {
          final qA = _quotes[a.symbol]?.currentPrice ?? a.avgBuyPrice;
          final qB = _quotes[b.symbol]?.currentPrice ?? b.avgBuyPrice;
          final valA = a.currentValue(qA) * (a.currency == 'USD' ? 15850 : 1);
          final valB = b.currentValue(qB) * (b.currency == 'USD' ? 15850 : 1);
          return valB.compareTo(valA);
        });
        break;
      case 'pnl_desc':
        list.sort((a, b) {
          final qA = _quotes[a.symbol]?.currentPrice ?? a.avgBuyPrice;
          final qB = _quotes[b.symbol]?.currentPrice ?? b.avgBuyPrice;
          return b.unrealizedPnLPct(qB).compareTo(a.unrealizedPnLPct(qA));
        });
        break;
      case 'alpha':
        list.sort((a, b) => a.symbol.compareTo(b.symbol));
        break;
    }

    return list;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        title: const Text(
          'Investment & Watchlist',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh Market Feed',
            onPressed: () {
              HapticFeedback.lightImpact();
              _loadPortfolioData();
            },
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Add Position',
            onPressed: _openAddHoldingSheet,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFF3B82F6),
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          tabs: [
            Tab(text: 'Holdings (${_holdings.length})'),
            Tab(text: 'Watchlist (${_watchlist.length})'),
            const Tab(text: 'Allocation & Risk'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF3B82F6)))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildHoldingsTab(),
                _buildWatchlistTab(),
                _buildAllocationTab(),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF3B82F6),
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text(
          _tabController.index == 1 ? 'Add Watchlist' : 'Add Position',
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        onPressed: () {
          if (_tabController.index == 1) {
            _openAddWatchlistSheet();
          } else {
            _openAddHoldingSheet();
          }
        },
      ),
    );
  }

  // =========================================================================
  // TAB 1: HOLDINGS
  // =========================================================================
  Widget _buildHoldingsTab() {
    final displayedHoldings = _filteredHoldings;

    return RefreshIndicator(
      onRefresh: _loadPortfolioData,
      color: const Color(0xFF3B82F6),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
        children: [
          // Hero Portfolio Valuation Terminal Card
          _buildPortfolioHeroCard(),
          const SizedBox(height: 16),

          // Category Filter Chips & Sort Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildCategoryFilterChip(null, 'All'),
                      _buildCategoryFilterChip(AssetType.stock, 'Stocks'),
                      _buildCategoryFilterChip(AssetType.crypto, 'Crypto'),
                      _buildCategoryFilterChip(AssetType.mutualFund, 'Funds'),
                      _buildCategoryFilterChip(AssetType.goldCommodity, 'Gold'),
                    ],
                  ),
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.sort_rounded, color: Colors.white70, size: 20),
                color: const Color(0xFF1E293B),
                onSelected: (val) => setState(() => _sortOption = val),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'value_desc',
                    child: Text('Highest Value', style: TextStyle(color: Colors.white)),
                  ),
                  const PopupMenuItem(
                    value: 'pnl_desc',
                    child: Text('Highest Return %', style: TextStyle(color: Colors.white)),
                  ),
                  const PopupMenuItem(
                    value: 'alpha',
                    child: Text('Alphabetical', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Holdings List
          if (displayedHoldings.isEmpty)
            _buildEmptyStateCard(
              title: 'No Holdings in this Category',
              subtitle: 'Tap "+ Add Position" to track your stocks, crypto or mutual funds.',
              buttonText: 'Add First Holding',
              onTap: _openAddHoldingSheet,
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: displayedHoldings.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (ctx, i) => _buildHoldingCard(displayedHoldings[i]),
            ),
        ],
      ),
    );
  }

  Widget _buildPortfolioHeroCard() {
    final s = _summary;
    final isPositive = s.isProfitable;
    final isDailyPositive = s.isDailyPositive;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Total Net Asset Value (NAV)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white60, fontSize: 13, fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isDailyPositive
                      ? const Color(0xFF10B981).withOpacity(0.15)
                      : const Color(0xFFEF4444).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      isDailyPositive ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                      color: isDailyPositive ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                      size: 13,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '24h: ${isDailyPositive ? '+' : ''}${s.dailyChangePct.toStringAsFixed(2)}%',
                      style: TextStyle(
                        color: isDailyPositive ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _idrFormatter.format(s.totalValueIdr),
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '≈ ${_usdFormatter.format(s.totalValueIdr / 15850.0)} USD',
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
          const SizedBox(height: 14),

          // Return metrics badge row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Capital Invested', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white54, fontSize: 11)),
                      const SizedBox(height: 2),
                      Text(
                        _idrFormatter.format(s.totalInvestedIdr),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('Unrealized Profit/Loss', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white54, fontSize: 11)),
                      const SizedBox(height: 2),
                      Text(
                        '${isPositive ? '+' : ''}${_idrFormatter.format(s.totalUnrealizedPnLIdr)} (${isPositive ? '+' : ''}${s.totalReturnPct.toStringAsFixed(1)}%)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isPositive ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Mini Allocation Segmented Bar
          if (s.totalValueIdr > 0) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SizedBox(
                height: 6,
                child: Row(
                  children: [
                    if ((s.allocationPctByType[AssetType.stock] ?? 0) > 0)
                      Expanded(
                        flex: (s.allocationPctByType[AssetType.stock] ?? 0).toInt().clamp(1, 100),
                        child: Container(color: AssetType.stock.color),
                      ),
                    if ((s.allocationPctByType[AssetType.crypto] ?? 0) > 0)
                      Expanded(
                        flex: (s.allocationPctByType[AssetType.crypto] ?? 0).toInt().clamp(1, 100),
                        child: Container(color: AssetType.crypto.color),
                      ),
                    if ((s.allocationPctByType[AssetType.mutualFund] ?? 0) > 0)
                      Expanded(
                        flex: (s.allocationPctByType[AssetType.mutualFund] ?? 0).toInt().clamp(1, 100),
                        child: Container(color: AssetType.mutualFund.color),
                      ),
                    if ((s.allocationPctByType[AssetType.goldCommodity] ?? 0) > 0)
                      Expanded(
                        flex: (s.allocationPctByType[AssetType.goldCommodity] ?? 0).toInt().clamp(1, 100),
                        child: Container(color: AssetType.goldCommodity.color),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: AssetType.values.map((type) {
                final pct = s.allocationPctByType[type] ?? 0.0;
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 8, height: 8, decoration: BoxDecoration(color: type.color, shape: BoxShape.circle)),
                    const SizedBox(width: 4),
                    Text(
                      '${type.shortLabel} ${pct.toStringAsFixed(1)}%',
                      style: const TextStyle(color: Colors.white60, fontSize: 10),
                    ),
                  ],
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCategoryFilterChip(AssetType? type, String label) {
    final isSelected = _selectedCategoryFilter == type;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: FilterChip(
        selected: isSelected,
        label: Text(label),
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : Colors.white70,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          fontSize: 12,
        ),
        backgroundColor: const Color(0xFF1E293B),
        selectedColor: const Color(0xFF3B82F6),
        checkmarkColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        onSelected: (_) {
          HapticFeedback.selectionClick();
          setState(() => _selectedCategoryFilter = type);
        },
      ),
    );
  }

  Widget _buildHoldingCard(InvestmentHolding holding) {
    final quote = _quotes[holding.symbol] ??
        AssetPriceQuote(
          symbol: holding.symbol,
          name: holding.name,
          assetType: holding.assetType,
          currentPrice: holding.avgBuyPrice,
          change24hPct: 0,
          change24hAmount: 0,
          high24h: holding.avgBuyPrice,
          low24h: holding.avgBuyPrice,
          currency: holding.currency,
          sparkline: [holding.avgBuyPrice, holding.avgBuyPrice],
          lastUpdated: DateTime.now(),
        );

    final currentVal = holding.currentValue(quote.currentPrice);
    final pnl = holding.unrealizedPnL(quote.currentPrice);
    final pnlPct = holding.unrealizedPnLPct(quote.currentPrice);
    final isProfitable = pnl >= 0;

    final currFmt = NumberFormat.currency(
      locale: 'id_ID',
      symbol: holding.currency == 'IDR' ? 'Rp ' : r'$ ',
      decimalDigits: holding.currency == 'IDR' ? 0 : 2,
    );

    return InkWell(
      onTap: () => _openHoldingDetail(holding),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          children: [
            // Asset class icon
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: holding.assetType.color.withOpacity(0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(holding.assetType.icon, color: holding.assetType.color, size: 22),
            ),
            const SizedBox(width: 12),

            // Symbol and Quantity
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        holding.symbol,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: holding.assetType.color.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          holding.assetType.shortLabel,
                          style: TextStyle(
                            color: holding.assetType.color,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${holding.sharesQuantity} ${holding.assetType == AssetType.stock ? 'sh' : 'units'} • Avg ${currFmt.format(holding.avgBuyPrice)}',
                    style: const TextStyle(color: Colors.white60, fontSize: 11),
                  ),
                ],
              ),
            ),

            // Sparkline
            Expanded(
              flex: 3,
              child: Center(
                child: InvestmentSparkline(
                  data: quote.sparkline,
                  isPositive: quote.isPositiveChange,
                  height: 32,
                  width: 70,
                ),
              ),
            ),

            // Value and PnL
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    currFmt.format(currentVal),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Icon(
                        isProfitable ? Icons.arrow_drop_up_rounded : Icons.arrow_drop_down_rounded,
                        color: isProfitable ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                        size: 16,
                      ),
                      Text(
                        '${isProfitable ? '+' : ''}${pnlPct.toStringAsFixed(1)}%',
                        style: TextStyle(
                          color: isProfitable ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // TAB 2: WATCHLIST & ALERTS
  // =========================================================================
  Widget _buildWatchlistTab() {
    final pinned = _watchlist.where((w) => w.isPinned).toList();

    return RefreshIndicator(
      onRefresh: _loadPortfolioData,
      color: const Color(0xFF3B82F6),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 80),
        children: [
          // Pinned Watchlist Carousel (if active)
          if (pinned.isNotEmpty) ...[
            const Row(
              children: [
                Icon(Icons.push_pin_rounded, color: Colors.amberAccent, size: 16),
                SizedBox(width: 6),
                Text(
                  'Pinned Watchlist',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: pinned.map((item) => _buildPinnedWatchCard(item)).toList(),
              ),
            ),
            const SizedBox(height: 20),
          ],

          // Full Watchlist Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tracked Assets (${_watchlist.length})',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              TextButton.icon(
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Add Ticker'),
                onPressed: _openAddWatchlistSheet,
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (_watchlist.isEmpty)
            _buildEmptyStateCard(
              title: 'Watchlist is Empty',
              subtitle: 'Monitor stock, crypto, and mutual fund target buy/sell price levels.',
              buttonText: 'Add to Watchlist',
              onTap: _openAddWatchlistSheet,
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _watchlist.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (ctx, i) => _buildWatchlistCard(_watchlist[i]),
            ),
        ],
      ),
    );
  }

  Widget _buildPinnedWatchCard(WatchlistItem item) {
    final quote = _quotes[item.symbol] ??
        AssetPriceQuote(
          symbol: item.symbol,
          name: item.name,
          assetType: item.assetType,
          currentPrice: 10000,
          change24hPct: 0,
          change24hAmount: 0,
          high24h: 10000,
          low24h: 10000,
          currency: item.currency,
          sparkline: [10000, 10000],
          lastUpdated: DateTime.now(),
        );

    final currFmt = NumberFormat.currency(
      locale: 'id_ID',
      symbol: item.currency == 'IDR' ? 'Rp ' : r'$ ',
      decimalDigits: item.currency == 'IDR' ? 0 : 2,
    );

    return Container(
      width: 160,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                item.symbol,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.star_rounded, color: Colors.amberAccent, size: 18),
                onPressed: () async {
                  await _service.toggleWatchlistPinned(item.id, false);
                  _loadPortfolioData();
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            currFmt.format(quote.currentPrice),
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                quote.isPositiveChange ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                color: quote.isPositiveChange ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                size: 14,
              ),
              const SizedBox(width: 4),
              Text(
                '${quote.isPositiveChange ? '+' : ''}${quote.change24hPct.toStringAsFixed(1)}%',
                style: TextStyle(
                  color: quote.isPositiveChange ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          InvestmentSparkline(
            data: quote.sparkline,
            isPositive: quote.isPositiveChange,
            height: 24,
            width: 130,
          ),
        ],
      ),
    );
  }

  Widget _buildWatchlistCard(WatchlistItem item) {
    final quote = _quotes[item.symbol] ??
        AssetPriceQuote(
          symbol: item.symbol,
          name: item.name,
          assetType: item.assetType,
          currentPrice: 10000,
          change24hPct: 0,
          change24hAmount: 0,
          high24h: 10000,
          low24h: 10000,
          currency: item.currency,
          sparkline: [10000, 10000],
          lastUpdated: DateTime.now(),
        );

    final currFmt = NumberFormat.currency(
      locale: 'id_ID',
      symbol: item.currency == 'IDR' ? 'Rp ' : r'$ ',
      decimalDigits: item.currency == 'IDR' ? 0 : 2,
    );

    return Dismissible(
      key: Key(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: const Color(0xFFEF4444),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_rounded, color: Colors.white),
      ),
      onDismissed: (_) async {
        HapticFeedback.mediumImpact();
        await _service.removeFromWatchlist(item.id);
        _loadPortfolioData();
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: item.alertTriggered ? Colors.amberAccent.withOpacity(0.4) : Colors.white12,
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                // Icon
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: item.assetType.color.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(item.assetType.icon, color: item.assetType.color, size: 20),
                ),
                const SizedBox(width: 12),

                // Symbol & Name
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            item.symbol,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          if (item.alertTriggered) ...[
                            const SizedBox(width: 6),
                            const Icon(Icons.notifications_active_rounded, color: Colors.amberAccent, size: 14),
                          ],
                        ],
                      ),
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white60, fontSize: 11),
                      ),
                    ],
                  ),
                ),

                // Price and 24h Change
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        currFmt.format(quote.currentPrice),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Icon(
                            quote.isPositiveChange ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                            color: quote.isPositiveChange ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                            size: 14,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '${quote.isPositiveChange ? '+' : ''}${quote.change24hPct.toStringAsFixed(1)}%',
                            style: TextStyle(
                              color: quote.isPositiveChange ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Pin / Star Button
                IconButton(
                  icon: Icon(
                    item.isPinned ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: item.isPinned ? Colors.amberAccent : Colors.white38,
                    size: 20,
                  ),
                  onPressed: () async {
                    HapticFeedback.selectionClick();
                    await _service.toggleWatchlistPinned(item.id, !item.isPinned);
                    _loadPortfolioData();
                  },
                ),
              ],
            ),

            // Alert Threshold Chips (if defined)
            if (item.targetBuyPrice != null || item.targetSellPrice != null) ...[
              const SizedBox(height: 8),
              const Divider(color: Colors.white12, height: 1),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      if (item.targetBuyPrice != null)
                        Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Buy target: ≤ ${currFmt.format(item.targetBuyPrice!)}',
                            style: const TextStyle(color: Color(0xFF10B981), fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                      if (item.targetSellPrice != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Sell target: ≥ ${currFmt.format(item.targetSellPrice!)}',
                            style: const TextStyle(color: Color(0xFFEF4444), fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                    ],
                  ),
                  InkWell(
                    onTap: () {
                      // 1-Tap Convert to Holding
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => HoldingTransactionFormSheet(
                          existingHolding: InvestmentHolding(
                            id: 'temp_${item.symbol}',
                            userId: 'default_user',
                            symbol: item.symbol,
                            name: item.name,
                            assetType: item.assetType,
                            sharesQuantity: 0,
                            avgBuyPrice: quote.currentPrice,
                            currency: item.currency,
                            createdAt: DateTime.now(),
                            updatedAt: DateTime.now(),
                          ),
                        ),
                      ).then((_) => _loadPortfolioData());
                    },
                    child: const Text(
                      'Log Buy +',
                      style: TextStyle(
                        color: Color(0xFF3B82F6),
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // TAB 3: ALLOCATION & RISK
  // =========================================================================
  Widget _buildAllocationTab() {
    final s = _summary;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 80),
      children: [
        // Diversification Distribution Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.pie_chart_rounded, color: Color(0xFF3B82F6), size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Asset Class Allocation',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ...AssetType.values.map((type) {
                final nominal = s.allocationByType[type] ?? 0.0;
                final pct = s.allocationPctByType[type] ?? 0.0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(color: type.color, shape: BoxShape.circle),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    type.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white, fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${_idrFormatter.format(nominal)} (${pct.toStringAsFixed(1)}%)',
                            style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (pct / 100.0).clamp(0.0, 1.0),
                          backgroundColor: Colors.white10,
                          valueColor: AlwaysStoppedAnimation(type.color),
                          minHeight: 6,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Concentration Risk Advisor Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: s.hasHighConcentrationRisk
                  ? Colors.amberAccent.withOpacity(0.4)
                  : const Color(0xFF10B981).withOpacity(0.4),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: s.hasHighConcentrationRisk
                      ? Colors.amberAccent.withOpacity(0.15)
                      : const Color(0xFF10B981).withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  s.hasHighConcentrationRisk ? Icons.warning_amber_rounded : Icons.verified_user_rounded,
                  color: s.hasHighConcentrationRisk ? Colors.amberAccent : const Color(0xFF10B981),
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.hasHighConcentrationRisk ? 'High Concentration Risk' : 'Healthy Diversification',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.hasHighConcentrationRisk
                          ? 'Over 50% of your portfolio is concentrated in a single asset class. Consider spreading into fixed income or gold to insulate against downturns.'
                          : 'Your portfolio is balanced across multiple asset classes with balanced exposure.',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Top Gainer and Top Loser Highlight
        if (s.topGainer != null || s.topLoser != null) ...[
          Row(
            children: [
              if (s.topGainer != null)
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF10B981).withOpacity(0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.workspace_premium_rounded, color: Color(0xFF10B981), size: 16),
                            SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                'Top Performer',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Colors.white70, fontSize: 11),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          s.topGainer!.symbol,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Text(
                          '+${s.topGainerReturnPct.toStringAsFixed(1)}% Return',
                          style: const TextStyle(
                            color: Color(0xFF10B981),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (s.topGainer != null && s.topLoser != null) const SizedBox(width: 12),
              if (s.topLoser != null)
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.trending_down_rounded, color: Color(0xFFEF4444), size: 16),
                            SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                'Needs Attention',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Colors.white70, fontSize: 11),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          s.topLoser!.symbol,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Text(
                          '${s.topLoserReturnPct.toStringAsFixed(1)}% Return',
                          style: const TextStyle(
                            color: Color(0xFFEF4444),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildEmptyStateCard({
    required String title,
    required String subtitle,
    required String buttonText,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(28),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF3B82F6).withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.insights_rounded, color: Color(0xFF3B82F6), size: 36),
          ),
          const SizedBox(height: 14),
          Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF3B82F6),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.add_rounded, color: Colors.white, size: 18),
            label: Text(buttonText, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            onPressed: onTap,
          ),
        ],
      ),
    );
  }
}
