import 'dart:async';
import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:peggy/data/models/commodity_price_item.dart';
import 'package:peggy/domain/services/commodity_price_service.dart';
import 'package:peggy/domain/services/notification_service.dart';
import 'package:peggy/presentation/widgets/commodity_trend_chart.dart';

class DailyItemPriceScreen extends StatefulWidget {
  final String? initialCountryCode;
  final String? initialRegion;

  const DailyItemPriceScreen({
    super.key,
    this.initialCountryCode,
    this.initialRegion,
  });

  @override
  State<DailyItemPriceScreen> createState() => _DailyItemPriceScreenState();
}

class _DailyItemPriceScreenState extends State<DailyItemPriceScreen> {
  final CommodityPriceService _service = CommodityPriceService();

  late CommodityCountry _selectedCountry;
  late String _selectedRegion;
  CommodityCategory? _selectedCategory; // null = All
  bool _onlyWatchlist = false;

  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  bool _isLoading = true;
  List<CommodityPriceItem> _items = [];
  List<CommodityPriceItem> _topMovers = [];

  // Price Spike Alerts & Sparkline Cache
  double _spikeThreshold = 3.0;
  bool _spikeAlertsEnabled = true;
  List<CommodityPriceItem> _spikingItems = [];
  final Map<String, List<CommodityPriceHistoryPoint>> _sparklines = {};

  @override
  void initState() {
    super.initState();
    _selectedCountry = CommodityCountry.findByCode(widget.initialCountryCode ?? 'ID');
    _selectedRegion = widget.initialRegion ?? _selectedCountry.regions.first;

    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim();
      });
      _loadData();
    });

    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    final items = await _service.getItems(
      countryCode: _selectedCountry.code,
      regionName: _selectedRegion,
      category: _selectedCategory,
      searchQuery: _searchQuery,
    );

    final topMovers = await _service.getTopMovers(
      countryCode: _selectedCountry.code,
      limit: 4,
    );

    final threshold = await _service.getSpikeThreshold();
    final alertsEnabled = await _service.isSpikeAlertsEnabled();
    final spiking = items.where((i) => i.priceChangePercent >= threshold).toList();

    // Trigger local push notification check if alerts enabled
    if (alertsEnabled && spiking.isNotEmpty) {
      unawaited(NotificationService().checkPriceSpikes(spiking));
    }

    // Preload sparkline points for all displayed items
    for (final item in items) {
      if (!_sparklines.containsKey(item.id)) {
        _sparklines[item.id] = await _service.getPriceHistory(item, days: 7);
      }
    }
    for (final mover in topMovers) {
      if (!_sparklines.containsKey(mover.id)) {
        _sparklines[mover.id] = await _service.getPriceHistory(mover, days: 7);
      }
    }

    if (mounted) {
      setState(() {
        _items = _onlyWatchlist ? items.where((i) => i.isBookmarked).toList() : items;
        _topMovers = topMovers;
        _spikeThreshold = threshold;
        _spikeAlertsEnabled = alertsEnabled;
        _spikingItems = spiking;
        _isLoading = false;
      });
    }
  }

  void _openPriceSpikeSettingsModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _PriceSpikeSettingsSheet(
        service: _service,
        currentThreshold: _spikeThreshold,
        alertsEnabled: _spikeAlertsEnabled,
        spikingCount: _spikingItems.length,
        onSettingsChanged: (threshold, enabled) {
          setState(() {
            _spikeThreshold = threshold;
            _spikeAlertsEnabled = enabled;
            _spikingItems = _items.where((i) => i.priceChangePercent >= threshold).toList();
          });
        },
      ),
    );
  }

  void _onCountryChanged(CommodityCountry country) {
    setState(() {
      _selectedCountry = country;
      _selectedRegion = country.regions.first;
    });
    _service.saveSelectedCountry(country.code);
    _loadData();
  }

  void _onRegionChanged(String region) {
    setState(() {
      _selectedRegion = region;
    });
    _service.saveSelectedRegion(region);
    _loadData();
  }

  void _openComparisonSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _RegionalComparisonSheet(
        country: _selectedCountry,
        service: _service,
      ),
    );
  }

  void _openItemDetail(CommodityPriceItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _ItemDetailSheet(item: item),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceSoft,
      appBar: AppBar(
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: GoogleFonts.inter(color: Colors.white, fontSize: 16),
                decoration: InputDecoration(
                  hintText: 'Search fuel, gas, or staples...',
                  hintStyle: GoogleFonts.inter(color: Colors.white60),
                  border: InputBorder.none,
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Daily Price Intelligence',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'BBM • Bright Gas • Sembako • Global Commodities',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
        actions: [
          IconButton(
            icon: Icon(
              _isSearching ? Icons.close : Icons.search,
              color: Colors.white,
            ),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _searchController.clear();
                  _searchQuery = '';
                  _isSearching = false;
                  _loadData();
                } else {
                  _isSearching = true;
                }
              });
            },
          ),
          IconButton(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.notifications_active_rounded, color: Colors.amberAccent),
                if (_spikingItems.isNotEmpty)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Colors.redAccent,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                      child: Text(
                        '${_spikingItems.length}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),
            tooltip: 'Price Spike Alerts',
            onPressed: _openPriceSpikeSettingsModal,
          ),
          IconButton(
            icon: const Icon(Icons.compare_arrows_rounded, color: Colors.white),
            tooltip: 'Compare Regions',
            onPressed: _openComparisonSheet,
          ),
          PopupMenuButton<CommodityCountry>(
            icon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_selectedCountry.flag, style: const TextStyle(fontSize: 18)),
                const Icon(Icons.arrow_drop_down, color: Colors.white, size: 18),
              ],
            ),
            tooltip: 'Switch Country',
            color: Colors.white,
            onSelected: _onCountryChanged,
            itemBuilder: (context) {
              return CommodityCountry.supportedCountries.map((c) {
                final isSelected = c.code == _selectedCountry.code;
                return PopupMenuItem<CommodityCountry>(
                  value: c,
                  child: Row(
                    children: [
                      Text(c.flag, style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          c.name,
                          style: GoogleFonts.inter(
                            color: isSelected ? AppColors.primaryNavy : const Color(0xFF0F172A),
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ),
                      Text(
                        c.currencyCode,
                        style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 11),
                      ),
                    ],
                  ),
                );
              }).toList();
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: AppColors.primaryNavy,
        backgroundColor: Colors.white,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Region Selector & Currency Pill
              _buildRegionBar(),

              // 2. Category Filter Chips
              _buildCategoryChips(),

              // 2.5 Price Spike Alerts Banner (if items exceeding threshold)
              if (_spikingItems.isNotEmpty) _buildSpikeAlertBanner(),

              // 3. Top Price Movers Carousel
              if (_searchQuery.isEmpty && _topMovers.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.local_fire_department, color: Colors.orangeAccent, size: 18),
                          const SizedBox(width: 4),
                          Text(
                            'Top Price Movers (24h)',
                            style: GoogleFonts.inter(
                              color: const Color(0xFF0F172A),
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${_selectedCountry.flag} ${_selectedCountry.code}',
                        style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 11),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 104,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _topMovers.length,
                    itemBuilder: (context, i) => _buildTopMoverCard(_topMovers[i]),
                  ),
                ),
              ],

              // 4. Section Header with count
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _selectedCategory?.displayName ?? 'All Commodities',
                      style: GoogleFonts.inter(
                        color: const Color(0xFF0F172A),
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${_items.length} items',
                      style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 12),
                    ),
                  ],
                ),
              ),

              // 5. Items List
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primaryNavy),
                  ),
                )
              else if (_items.isEmpty)
                _buildEmptyState()
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _items.length,
                  itemBuilder: (context, i) => _buildItemCard(_items[i]),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRegionBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.location_on, color: AppColors.primaryNavy, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedCountry.regions.contains(_selectedRegion)
                    ? _selectedRegion
                    : _selectedCountry.regions.first,
                dropdownColor: Colors.white,
                icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF64748B)),
                style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontSize: 13, fontWeight: FontWeight.w600),
                isExpanded: true,
                onChanged: (val) {
                  if (val != null) _onRegionChanged(val);
                },
                items: _selectedCountry.regions.map((region) {
                  return DropdownMenuItem<String>(
                    value: region,
                    child: Text(region),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${_selectedCountry.currencyCode} (${_selectedCountry.currencySymbol})',
              style: GoogleFonts.inter(color: AppColors.primaryBlue, fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          FilterChip(
            selected: _selectedCategory == null && !_onlyWatchlist,
            label: const Text('🌐 All'),
            labelStyle: GoogleFonts.inter(
              fontSize: 12,
              color: (_selectedCategory == null && !_onlyWatchlist) ? Colors.white : const Color(0xFF475569),
              fontWeight: FontWeight.bold,
            ),
            backgroundColor: Colors.white,
            selectedColor: AppColors.primaryNavy,
            checkmarkColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            side: BorderSide(
              color: (_selectedCategory == null && !_onlyWatchlist) ? AppColors.primaryNavy : AppColors.cardBorder,
            ),
            onSelected: (_) {
              setState(() {
                _selectedCategory = null;
                _onlyWatchlist = false;
              });
              _loadData();
            },
          ),
          const SizedBox(width: 6),
          FilterChip(
            selected: _selectedCategory == CommodityCategory.fuel,
            label: const Text('⛽ Fuel (BBM)'),
            labelStyle: GoogleFonts.inter(
              fontSize: 12,
              color: _selectedCategory == CommodityCategory.fuel ? Colors.white : const Color(0xFF475569),
              fontWeight: FontWeight.bold,
            ),
            backgroundColor: Colors.white,
            selectedColor: AppColors.primaryNavy,
            checkmarkColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            side: BorderSide(
              color: _selectedCategory == CommodityCategory.fuel ? AppColors.primaryNavy : AppColors.cardBorder,
            ),
            onSelected: (_) {
              setState(() {
                _selectedCategory = CommodityCategory.fuel;
                _onlyWatchlist = false;
              });
              _loadData();
            },
          ),
          const SizedBox(width: 6),
          FilterChip(
            selected: _selectedCategory == CommodityCategory.lpgGas,
            label: const Text('🔥 Gas (LPG)'),
            labelStyle: GoogleFonts.inter(
              fontSize: 12,
              color: _selectedCategory == CommodityCategory.lpgGas ? Colors.white : const Color(0xFF475569),
              fontWeight: FontWeight.bold,
            ),
            backgroundColor: Colors.white,
            selectedColor: AppColors.primaryNavy,
            checkmarkColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            side: BorderSide(
              color: _selectedCategory == CommodityCategory.lpgGas ? AppColors.primaryNavy : AppColors.cardBorder,
            ),
            onSelected: (_) {
              setState(() {
                _selectedCategory = CommodityCategory.lpgGas;
                _onlyWatchlist = false;
              });
              _loadData();
            },
          ),
          const SizedBox(width: 6),
          FilterChip(
            selected: _selectedCategory == CommodityCategory.stapleFood,
            label: const Text('🌾 Sembako / Staples'),
            labelStyle: GoogleFonts.inter(
              fontSize: 12,
              color: _selectedCategory == CommodityCategory.stapleFood ? Colors.white : const Color(0xFF475569),
              fontWeight: FontWeight.bold,
            ),
            backgroundColor: Colors.white,
            selectedColor: AppColors.primaryNavy,
            checkmarkColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            side: BorderSide(
              color: _selectedCategory == CommodityCategory.stapleFood ? AppColors.primaryNavy : AppColors.cardBorder,
            ),
            onSelected: (_) {
              setState(() {
                _selectedCategory = CommodityCategory.stapleFood;
                _onlyWatchlist = false;
              });
              _loadData();
            },
          ),
          const SizedBox(width: 6),
          FilterChip(
            selected: _onlyWatchlist,
            label: const Text('⭐ Watchlist'),
            labelStyle: GoogleFonts.inter(
              fontSize: 12,
              color: _onlyWatchlist ? Colors.white : const Color(0xFF475569),
              fontWeight: FontWeight.bold,
            ),
            backgroundColor: Colors.white,
            selectedColor: AppColors.primaryNavy,
            checkmarkColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            side: BorderSide(
              color: _onlyWatchlist ? AppColors.primaryNavy : AppColors.cardBorder,
            ),
            onSelected: (val) {
              setState(() {
                _onlyWatchlist = val;
              });
              _loadData();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSpikeAlertBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626), size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '🚨 Price Spike Alert Active',
                      style: GoogleFonts.inter(
                        color: const Color(0xFF991B1B),
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${_spikingItems.length} items spiked over +${_spikeThreshold.toStringAsFixed(1)}% threshold',
                      style: GoogleFonts.inter(color: const Color(0xFFB91C1C), fontSize: 11),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: _openPriceSpikeSettingsModal,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.tune, color: Color(0xFFB91C1C), size: 14),
                      const SizedBox(width: 4),
                      Text(
                        'Tune',
                        style: GoogleFonts.inter(color: const Color(0xFFB91C1C), fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _spikingItems.take(4).map((item) {
              return InkWell(
                onTap: () => _openItemDetail(item),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFCA5A5)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.name,
                        style: GoogleFonts.inter(color: const Color(0xFF7F1D1D), fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        item.changeFormatted,
                        style: GoogleFonts.inter(color: const Color(0xFFDC2626), fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildTopMoverCard(CommodityPriceItem item) {
    final sparklinePoints = _sparklines[item.id] ?? [];

    return Container(
      width: 180,
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: item.isIncrease
              ? const Color(0xFFFECACA)
              : item.isDecrease
                  ? const Color(0xFFA7F3D0)
                  : AppColors.cardBorder,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openItemDetail(item),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: const Color(0xFF0F172A),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Icon(item.trendIcon, color: item.trendColor, size: 16),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    '${item.formattedPrice} / ${item.unit}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: AppColors.primaryNavy,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (sparklinePoints.isNotEmpty) ...[
                  const SizedBox(width: 4),
                  CommoditySparkline(
                    points: sparklinePoints,
                    color: item.trendColor,
                    width: 44,
                    height: 18,
                  ),
                ],
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    item.regionName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 10),
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: item.trendColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    item.changeFormatted,
                    style: GoogleFonts.inter(
                      color: item.trendColor,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemCard(CommodityPriceItem item) {
    final sparklinePoints = _sparklines[item.id] ?? [];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: item.priceChangePercent >= _spikeThreshold
              ? const Color(0xFFFECACA)
              : item.isFallback
                  ? const Color(0xFFFDE68A)
                  : AppColors.cardBorder,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openItemDetail(item),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: item.category.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(item.category.icon, color: item.category.color, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.name,
                                style: GoogleFonts.inter(
                                  color: const Color(0xFF0F172A),
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (item.priceChangePercent >= _spikeThreshold) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEE2E2),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: const Color(0xFFFCA5A5)),
                                ),
                                child: Text(
                                  'SPIKE',
                                  style: GoogleFonts.inter(
                                    color: const Color(0xFFDC2626),
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                            if (item.isSubsidized) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: const Color(0xFFBFDBFE)),
                                ),
                                child: Text(
                                  'Subsidi',
                                  style: GoogleFonts.inter(
                                    color: AppColors.primaryBlue,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                            IconButton(
                              icon: Icon(
                                item.isBookmarked ? Icons.star_rounded : Icons.star_border_rounded,
                                color: item.isBookmarked ? const Color(0xFFF59E0B) : const Color(0xFF94A3B8),
                                size: 22,
                              ),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () async {
                                await _service.toggleBookmark(item.id);
                                _loadData();
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${item.regionName} • ${item.category.displayName}',
                          style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(color: AppColors.cardBorder, height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            item.formattedPrice,
                            style: GoogleFonts.inter(
                              color: const Color(0xFF0F172A),
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            ' / ${item.unit}',
                            style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 12),
                          ),
                        ],
                      ),
                      if (item.normalizedPricePerLiter != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          '≈ \$${item.normalizedPricePerLiter!.toStringAsFixed(2)} / L',
                          style: GoogleFonts.inter(color: AppColors.primaryBlue, fontSize: 11),
                        ),
                      ],
                    ],
                  ),
                  if (sparklinePoints.isNotEmpty)
                    CommoditySparkline(
                      points: sparklinePoints,
                      color: item.trendColor,
                      width: 72,
                      height: 26,
                    ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: item.trendColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(item.trendIcon, color: item.trendColor, size: 14),
                            const SizedBox(width: 3),
                            Text(
                              item.changeFormatted,
                              style: GoogleFonts.inter(
                                color: item.trendColor,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.isFallback ? '⚠️ ${item.sourceProvider}' : item.sourceProvider,
                        style: GoogleFonts.inter(
                          color: item.isFallback ? const Color(0xFFD97706) : const Color(0xFF94A3B8),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Center(
        child: Column(
          children: [
            const Icon(Icons.search_off_rounded, color: Color(0xFF94A3B8), size: 48),
            const SizedBox(height: 12),
            Text(
              'No items found',
              style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Try adjusting your region, category, or search keywords.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(color: Colors.white38, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

/// Regional Comparison Bottom Sheet
class _RegionalComparisonSheet extends StatefulWidget {
  final CommodityCountry country;
  final CommodityPriceService service;

  const _RegionalComparisonSheet({required this.country, required this.service});

  @override
  State<_RegionalComparisonSheet> createState() => _RegionalComparisonSheetState();
}

class _RegionalComparisonSheetState extends State<_RegionalComparisonSheet> {
  late String _regionA;
  late String _regionB;
  bool _isLoading = true;
  List<RegionPriceComparison> _comparisons = [];

  @override
  void initState() {
    super.initState();
    final nonAllRegions = widget.country.regions.where((r) => r != 'All Regions').toList();
    _regionA = nonAllRegions.isNotEmpty ? nonAllRegions.first : 'DKI Jakarta';
    _regionB = nonAllRegions.length > 1 ? nonAllRegions[1] : _regionA;
    _runComparison();
  }

  Future<void> _runComparison() async {
    setState(() => _isLoading = true);
    final res = await widget.service.compareRegions(
      countryCode: widget.country.code,
      regionA: _regionA,
      regionB: _regionB,
    );
    if (mounted) {
      setState(() {
        _comparisons = res;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final availableRegions = widget.country.regions.where((r) => r != 'All Regions').toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.compare_arrows_rounded, color: AppColors.primaryNavy, size: 24),
              const SizedBox(width: 8),
              Text(
                'Regional Price Comparison',
                style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          Text(
            'Compare commodity & fuel prices between two regions in ${widget.country.name}',
            style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 12),
          ),
          const SizedBox(height: 16),

          // Selectors Row
          Row(
            children: [
              Expanded(
                child: _buildRegionDropdown('Region A', _regionA, availableRegions, (v) {
                  setState(() => _regionA = v!);
                  _runComparison();
                }),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text('vs', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
              ),
              Expanded(
                child: _buildRegionDropdown('Region B', _regionB, availableRegions, (v) {
                  setState(() => _regionB = v!);
                  _runComparison();
                }),
              ),
            ],
          ),
          const Divider(color: AppColors.cardBorder, height: 24),

          // Comparison List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primaryNavy))
                : _comparisons.isEmpty
                    ? Center(
                        child: Text(
                          'No identical items found between $_regionA and $_regionB',
                          style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 13),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _comparisons.length,
                        itemBuilder: (context, i) {
                          final c = _comparisons[i];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.cardBorder),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x06000000),
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        c.itemName,
                                        style: GoogleFonts.inter(
                                          color: const Color(0xFF0F172A),
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      c.categoryName,
                                      style: GoogleFonts.inter(color: AppColors.primaryBlue, fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(c.regionA, style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 11)),
                                        Text(
                                          '${c.currencySymbol} ${c.priceA.toStringAsFixed(0)}',
                                          style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      children: [
                                        Text(
                                          c.isIdentical
                                              ? 'Same Price'
                                              : '${c.percentDiff > 0 ? '+' : ''}${c.percentDiff.toStringAsFixed(1)}%',
                                          style: GoogleFonts.inter(
                                            color: c.isIdentical
                                                ? const Color(0xFF64748B)
                                                : c.percentDiff > 0
                                                    ? Colors.red
                                                    : Colors.green,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                        Text(
                                          c.isIdentical ? '0 diff' : 'diff: ${c.priceDiff.toStringAsFixed(0)}',
                                          style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 10),
                                        ),
                                      ],
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(c.regionB, style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 11)),
                                        Text(
                                          '${c.currencySymbol} ${c.priceB.toStringAsFixed(0)}',
                                          style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildRegionDropdown(
    String label,
    String value,
    List<String> options,
    ValueChanged<String?> onChanged,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 10)),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              dropdownColor: Colors.white,
              icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF64748B)),
              style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontSize: 12, fontWeight: FontWeight.bold),
              onChanged: onChanged,
              items: options.map((opt) {
                return DropdownMenuItem<String>(
                  value: opt,
                  child: Text(opt, overflow: TextOverflow.ellipsis),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Item Detail Bottom Sheet with Trend Line Chart & Spike Callout
class _ItemDetailSheet extends StatefulWidget {
  final CommodityPriceItem item;

  const _ItemDetailSheet({required this.item});

  @override
  State<_ItemDetailSheet> createState() => _ItemDetailSheetState();
}

class _ItemDetailSheetState extends State<_ItemDetailSheet> {
  final CommodityPriceService _service = CommodityPriceService();
  int _selectedDays = 14;
  List<CommodityPriceHistoryPoint> _historyPoints = [];
  bool _isLoadingHistory = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoadingHistory = true);
    final points = await _service.getPriceHistory(widget.item, days: _selectedDays);
    if (mounted) {
      setState(() {
        _historyPoints = points;
        _isLoadingHistory = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header info
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: item.category.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(item.category.icon, color: item.category.color, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '${item.regionName} • ${item.category.displayName}',
                        style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: item.trendColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(item.trendIcon, color: item.trendColor, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        item.changeFormatted,
                        style: GoogleFonts.inter(
                          color: item.trendColor,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Trend Line Chart Section
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x06000000),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.show_chart_rounded, color: AppColors.primaryBlue, size: 18),
                          const SizedBox(width: 6),
                          Text(
                            'Price Movement Trend',
                            style: GoogleFonts.inter(
                              color: const Color(0xFF0F172A),
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        'Interactive Chart',
                        style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 11),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_isLoadingHistory)
                    Container(
                      height: 140,
                      alignment: Alignment.center,
                      child: const CircularProgressIndicator(color: AppColors.primaryNavy),
                    )
                  else
                    CommodityTrendLineChart(
                      item: item,
                      points: _historyPoints,
                      selectedDays: _selectedDays,
                      onDaysChanged: (days) {
                        setState(() => _selectedDays = days);
                        _loadHistory();
                      },
                    ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Price Details Breakdown
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceSoft,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                children: [
                  _buildRow('Current Price', '${item.formattedPrice} / ${item.unit}', isHighlight: true),
                  if (item.previousPrice != null)
                    _buildRow('Previous Price', '${item.currencySymbol} ${item.previousPrice!.toStringAsFixed(0)} / ${item.unit}'),
                  _buildRow('24h Change', item.changeFormatted, color: item.trendColor),
                  _buildRow('Subsidy Status', item.isSubsidized ? 'Government Subsidized' : 'Non-Subsidized Market Rate'),
                  _buildRow('Data Source', item.sourceProvider),
                  if (item.isFallback)
                    _buildRow('Source Status', 'Fallback CMS Backup', color: const Color(0xFFD97706)),
                  if (item.normalizedPricePerLiter != null)
                    _buildRow('Metric Normalization', '\$${item.normalizedPricePerLiter!.toStringAsFixed(2)} / Liter'),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.check, size: 18),
                label: const Text('Close'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryNavy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(String label, String value, {bool isHighlight = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 12)),
          Text(
            value,
            style: GoogleFonts.inter(
              color: color ?? (isHighlight ? AppColors.primaryBlue : const Color(0xFF0F172A)),
              fontSize: isHighlight ? 15 : 12,
              fontWeight: isHighlight ? FontWeight.bold : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Price Spike Alerts Settings Sheet
class _PriceSpikeSettingsSheet extends StatefulWidget {
  final CommodityPriceService service;
  final double currentThreshold;
  final bool alertsEnabled;
  final int spikingCount;
  final Function(double, bool) onSettingsChanged;

  const _PriceSpikeSettingsSheet({
    required this.service,
    required this.currentThreshold,
    required this.alertsEnabled,
    required this.spikingCount,
    required this.onSettingsChanged,
  });

  @override
  State<_PriceSpikeSettingsSheet> createState() => _PriceSpikeSettingsSheetState();
}

class _PriceSpikeSettingsSheetState extends State<_PriceSpikeSettingsSheet> {
  late double _threshold;
  late bool _enabled;
  bool _isSendingTest = false;

  static const List<double> _thresholdPresets = [2.0, 3.0, 5.0, 8.0, 10.0];

  @override
  void initState() {
    super.initState();
    _threshold = widget.currentThreshold;
    _enabled = widget.alertsEnabled;
  }

  Future<void> _updateThreshold(double val) async {
    setState(() => _threshold = val);
    await widget.service.setSpikeThreshold(val);
    widget.onSettingsChanged(_threshold, _enabled);
  }

  Future<void> _updateEnabled(bool val) async {
    setState(() => _enabled = val);
    await widget.service.setSpikeAlertsEnabled(val);
    widget.onSettingsChanged(_threshold, _enabled);
  }

  Future<void> _sendTestAlert() async {
    setState(() => _isSendingTest = true);
    final notificationService = NotificationService();
    notificationService.dispatchPriceSpikeAlert(
      itemName: 'Pertamax Turbo (RON 98)',
      formattedPrice: 'Rp 14,400',
      changePercent: _threshold + 2.5,
    );
    await Future.delayed(const Duration(milliseconds: 600));
    if (mounted) {
      setState(() => _isSendingTest = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Test price spike alert (+${(_threshold + 2.5).toStringAsFixed(1)}%) dispatched to notification tray!'),
          backgroundColor: Colors.teal,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.notifications_active_rounded, color: Color(0xFFD97706), size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Price Spike Alert Intelligence',
                      style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Get notified when fuel, gas, or staples surge',
                      style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Enable toggle
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Enable Spike Alerts',
                      style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'In-app banner & push alerts on major price increases',
                      style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 11),
                    ),
                  ],
                ),
                Switch(
                  value: _enabled,
                  activeColor: AppColors.primaryNavy,
                  onChanged: _updateEnabled,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Sensitivity Preset Chips
          Text(
            'Alert Sensitivity Threshold',
            style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontSize: 13, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _thresholdPresets.map((preset) {
              final isSelected = (_threshold - preset).abs() < 0.1;
              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => _updateThreshold(preset),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primaryNavy : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected ? AppColors.primaryNavy : AppColors.cardBorder,
                    ),
                  ),
                  child: Text(
                    '+${preset.toStringAsFixed(0)}% Surge',
                    style: GoogleFonts.inter(
                      color: isSelected ? Colors.white : const Color(0xFF475569),
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 20),

          // Status & Test Alert Row
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: _isSendingTest
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryNavy))
                      : const Icon(Icons.send_rounded, size: 16, color: AppColors.primaryNavy),
                  label: Text('Send Test Alert', style: GoogleFonts.inter(color: AppColors.primaryNavy, fontSize: 12, fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primaryNavy),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: _isSendingTest ? null : _sendTestAlert,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryNavy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Save & Close', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}