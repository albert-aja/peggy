import 'package:peggy/domain/services/peep_shield_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:peggy/data/models/currency_history_models.dart';
import 'package:peggy/data/models/exchange_rate_data.dart';
import 'package:peggy/domain/services/currency_exchange_service.dart';
import 'package:peggy/presentation/screens/currency_detail_screen.dart';

class CurrencyExchangeScreen extends StatefulWidget {
  final String? initialFrom;
  final String? initialTo;

  const CurrencyExchangeScreen({
    super.key,
    this.initialFrom,
    this.initialTo,
  });

  @override
  State<CurrencyExchangeScreen> createState() => _CurrencyExchangeScreenState();
}

class _CurrencyExchangeScreenState extends State<CurrencyExchangeScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final CurrencyExchangeService _exchangeService = CurrencyExchangeService();

  late String _fromCurrency;
  late String _toCurrency;
  late String _boardBaseCurrency;

  final TextEditingController _amountController = TextEditingController(text: '100');
  double _convertedAmount = 0.0;

  ExchangeRateData? _ratesData;
  bool _isLoading = true;
  String _searchQuery = '';
  SmartBaseCurrencyResult? _smartBaseResult;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    _fromCurrency = widget.initialFrom ?? 'USD';
    _toCurrency = widget.initialTo ?? 'IDR';
    _boardBaseCurrency = 'IDR';

    _amountController.addListener(_recalculate);
    _loadRates();
    _detectSmartBase();
  }

  Future<void> _detectSmartBase() async {
    final result = await _exchangeService.detectSmartBaseCurrency();
    if (mounted) {
      setState(() {
        _smartBaseResult = result;
        if (widget.initialFrom == null && widget.initialTo == null) {
          _boardBaseCurrency = result.currency;
        }
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadRates({bool forceRefresh = false}) async {
    setState(() => _isLoading = true);
    final data = await _exchangeService.getRates(forceRefresh: forceRefresh);
    if (mounted) {
      setState(() {
        _ratesData = data;
        _isLoading = false;
      });
      _recalculate();
    }
  }

  void _recalculate() {
    final amt = double.tryParse(_amountController.text.replaceAll(',', '').trim()) ?? 0.0;
    if (_ratesData != null) {
      final res = _ratesData!.convert(amt, _fromCurrency, _toCurrency);
      setState(() {
        _convertedAmount = res;
      });
    }
  }

  void _swapCurrencies() {
    setState(() {
      final temp = _fromCurrency;
      _fromCurrency = _toCurrency;
      _toCurrency = temp;
    });
    _recalculate();
  }

  void _selectQuickPair(String from, String to) {
    setState(() {
      _fromCurrency = from;
      _toCurrency = to;
    });
    _recalculate();
  }

  void _addQuickAmount(double delta) {
    final current = double.tryParse(_amountController.text.replaceAll(',', '').trim()) ?? 0.0;
    final updated = current + delta;
    _amountController.text = updated % 1 == 0 ? updated.toInt().toString() : updated.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Currency & Exchange'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Rates',
            onPressed: () => _loadRates(forceRefresh: true),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.calculate_outlined), text: 'Calculator'),
            Tab(icon: Icon(Icons.trending_up), text: 'Live Rates'),
          ],
        ),
      ),
      body: _isLoading && _ratesData == null
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildCalculatorTab(),
                _buildLiveRatesTab(),
              ],
            ),
    );
  }

  // ================= TAB 1: CALCULATOR =================

  Widget _buildCalculatorTab() {
    final fromInfo = _exchangeService.getCurrencyInfo(_fromCurrency);
    final toInfo = _exchangeService.getCurrencyInfo(_toCurrency);

    final fromRate = _ratesData?.getRate(_fromCurrency, _toCurrency) ?? 0.0;
    final inverseRate = _ratesData?.getRate(_toCurrency, _fromCurrency) ?? 0.0;

    final numberFormat = NumberFormat('#,##0.##');

    return RefreshIndicator(
      onRefresh: () => _loadRates(forceRefresh: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Quick currency pairs shortcuts
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildPairChip('USD', 'IDR'),
                  _buildPairChip('SGD', 'IDR'),
                  _buildPairChip('EUR', 'IDR'),
                  _buildPairChip('JPY', 'IDR'),
                  _buildPairChip('MYR', 'IDR'),
                  _buildPairChip('AUD', 'IDR'),
                  _buildPairChip('GBP', 'USD'),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 1. "From" Currency Input Card
            _buildCurrencyCard(
              title: 'You Pay',
              currency: _fromCurrency,
              info: fromInfo,
              isInput: true,
              controller: _amountController,
              onCurrencyChanged: (newCode) {
                if (newCode != null) {
                  setState(() => _fromCurrency = newCode);
                  _recalculate();
                }
              },
            ),

            // Swap Button Anchor
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: InkWell(
                  key: const ValueKey('swap_currencies_button'),
                  onTap: _swapCurrencies,
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Theme.of(context).primaryColor.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.swap_vert, color: Colors.white, size: 24),
                  ),
                ),
              ),
            ),

            // 2. "To" Currency Output Card
            _buildCurrencyCard(
              title: 'You Get',
              currency: _toCurrency,
              info: toInfo,
              isInput: false,
              displayAmount: numberFormat.format(_convertedAmount),
              onCurrencyChanged: (newCode) {
                if (newCode != null) {
                  setState(() => _toCurrency = newCode);
                  _recalculate();
                }
              },
            ),
            const SizedBox(height: 14),

            // Quick Amount Modifier Chips
            Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildQuickAddChip('+10', 10),
                        _buildQuickAddChip('+50', 50),
                        _buildQuickAddChip('+100', 100),
                        _buildQuickAddChip('+500', 500),
                        _buildQuickAddChip('+1k', 1000),
                        _buildQuickAddChip('+10k', 10000),
                      ],
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => _amountController.text = '0',
                  child: const Text('Clear', style: TextStyle(color: Colors.grey)),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Exchange Rate Conversion Info Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text(fromInfo.flag, style: const TextStyle(fontSize: 16)),
                          const SizedBox(width: 6),
                          Text(
                            '1 ${fromInfo.code} = ${_formatRate(fromRate)} ${toInfo.code}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.copy, size: 16),
                        tooltip: 'Copy Converted Amount',
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: _convertedAmount.toStringAsFixed(2)));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Copied $toInfo.symbol${_convertedAmount.toStringAsFixed(2)} to clipboard!'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text(toInfo.flag, style: const TextStyle(fontSize: 16)),
                          const SizedBox(width: 6),
                          Text(
                            '1 ${toInfo.code} = ${_formatRate(inverseRate)} ${fromInfo.code}',
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                      Text(
                        _ratesData != null
                            ? 'Updated ${DateFormat('HH:mm').format(_ratesData!.lastUpdated)}'
                            : 'Offline rates',
                        style: const TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // View Currency Detail Page Action Button
            OutlinedButton.icon(
              icon: const Icon(Icons.show_chart, size: 18),
              label: Text('View Historical Chart & Trend Analysis ($_fromCurrency / $_toCurrency)'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CurrencyDetailScreen(
                      currencyCode: _fromCurrency,
                      baseCurrency: _toCurrency,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrencyCard({
    required String title,
    required String currency,
    required CurrencyInfo info,
    required bool isInput,
    TextEditingController? controller,
    String? displayAmount,
    required ValueChanged<String?> onCurrencyChanged,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: TextStyle(fontSize: 12, color: Colors.grey[600], fontWeight: FontWeight.w600)),
                // Currency Picker Dropdown Button
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: currency,
                      isDense: true,
                      items: CurrencyExchangeService.supportedCurrencies.map((c) {
                        return DropdownMenuItem<String>(
                          value: c.code,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(c.flag, style: const TextStyle(fontSize: 16)),
                              const SizedBox(width: 6),
                              Text(c.code, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: onCurrencyChanged,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  info.symbol,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: isInput
                      ? TextField(
                          controller: controller,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            hintText: '0.00',
                          ),
                        )
                      : Text(
                          displayAmount ?? '0.00',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).primaryColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                ),
              ],
            ),
            Text(info.name, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildPairChip(String from, String to) {
    final isSelected = _fromCurrency == from && _toCurrency == to;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        label: Text('$from ⇄ $to'),
        backgroundColor: isSelected ? Theme.of(context).primaryColor.withValues(alpha: 0.15) : null,
        labelStyle: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? Theme.of(context).primaryColor : null,
        ),
        onPressed: () => _selectQuickPair(from, to),
      ),
    );
  }

  Widget _buildQuickAddChip(String label, double amount) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ActionChip(
        label: Text(label, style: const TextStyle(fontSize: 11)),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        onPressed: () => _addQuickAmount(amount),
      ),
    );
  }

  // ================= TAB 2: LIVE RATES BOARD =================

  Widget _buildLiveRatesTab() {
    final currencies = CurrencyExchangeService.supportedCurrencies.where((c) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return c.code.toLowerCase().contains(q) || c.name.toLowerCase().contains(q);
    }).toList();

    return ValueListenableBuilder<List<String>>(
      valueListenable: _exchangeService.favoritesNotifier,
      builder: (context, favorites, _) {
        return Column(
          children: [
            // Top Filter Bar: Base Currency, Smart Detection & Search
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              color: Theme.of(context).scaffoldBackgroundColor,
              child: Column(
                children: [
                  // Smart Base Currency Indicator Banner
                  if (_smartBaseResult != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Theme.of(context).primaryColor.withValues(alpha: 0.15)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.auto_awesome, size: 14, color: Colors.amber),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Smart Base: ${_smartBaseResult!.currency} • ${_smartBaseResult!.description}',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          InkWell(
                            onTap: _detectSmartBase,
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 4),
                              child: Icon(Icons.refresh, size: 14, color: Colors.grey),
                            ),
                          ),
                        ],
                      ),
                    ),

                  Row(
                    children: [
                      const Text('Base Currency: ', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                        decoration: BoxDecoration(
                          color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _boardBaseCurrency,
                            isDense: true,
                            items: CurrencyExchangeService.supportedCurrencies.map((c) {
                              return DropdownMenuItem<String>(
                                value: c.code,
                                child: Row(
                                  children: [
                                    Text(c.flag),
                                    const SizedBox(width: 6),
                                    Text('${c.code} (${c.name})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                  ],
                                ),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _boardBaseCurrency = val);
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'Search currency (e.g. USD, Yen, Euro)...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      isDense: true,
                      filled: true,
                      fillColor: Colors.grey.withValues(alpha: 0.08),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    onChanged: (val) => setState(() => _searchQuery = val),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Pinned Watchlist Carousel (if active and not filtering heavily)
            if (_searchQuery.isEmpty && favorites.isNotEmpty)
              _buildPinnedWatchlistSection(favorites),

            // Live Rates List
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => _loadRates(forceRefresh: true),
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  itemCount: currencies.length,
                  separatorBuilder: (_, _) => const Divider(height: 1, indent: 64),
                  itemBuilder: (context, index) {
                    final curr = currencies[index];
                    final isSelf = curr.code == _boardBaseCurrency;
                    final rate = _ratesData?.getRate(_boardBaseCurrency, curr.code) ?? 0.0;
                    final inverse = _ratesData?.getRate(curr.code, _boardBaseCurrency) ?? 0.0;
                    final isFav = favorites.contains(curr.code);

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.grey.withValues(alpha: 0.12),
                        child: Text(curr.flag, style: const TextStyle(fontSize: 20)),
                      ),
                      title: Row(
                        children: [
                          Text(curr.code, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          const SizedBox(width: 8),
                          Text(curr.symbol, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                        ],
                      ),
                      subtitle: Text(curr.name, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                isSelf ? '1.0000' : _formatRate(rate),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: isSelf ? Colors.grey : Theme.of(context).primaryColor,
                                ),
                              ),
                              if (!isSelf)
                                Text(
                                  '1 ${curr.code} = ${_formatRate(inverse)} $_boardBaseCurrency',
                                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                                ),
                            ],
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: Icon(
                              isFav ? Icons.star : Icons.star_border,
                              color: isFav ? Colors.amber : Colors.grey.shade400,
                              size: 20,
                            ),
                            tooltip: isFav ? 'Unpin' : 'Pin to Watchlist',
                            onPressed: () => _exchangeService.toggleFavorite(curr.code),
                          ),
                        ],
                      ),
                      onTap: () async {
                        final result = await Navigator.push<Map<String, String>>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CurrencyDetailScreen(
                              currencyCode: curr.code,
                              baseCurrency: _boardBaseCurrency,
                            ),
                          ),
                        );
                        if (result != null && mounted) {
                          setState(() {
                            _fromCurrency = result['from'] ?? _fromCurrency;
                            _toCurrency = result['to'] ?? _toCurrency;
                            _tabController.index = 0;
                          });
                          _recalculate();
                        }
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPinnedWatchlistSection(List<String> favorites) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.04),
        border: Border(bottom: BorderSide(color: Colors.grey.withValues(alpha: 0.15))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.star, size: 16, color: Colors.amber),
                    SizedBox(width: 6),
                    Text(
                      'Pinned Watchlist',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                Text(
                  '${favorites.length} pinned',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 78,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: favorites.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final code = favorites[index];
                final info = _exchangeService.getCurrencyInfo(code);
                final rate = _ratesData?.getRate(_boardBaseCurrency, code) ??
                    _exchangeService.getExchangeRate(_boardBaseCurrency, code);

                return InkWell(
                  onTap: () async {
                    final result = await Navigator.push<Map<String, String>>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CurrencyDetailScreen(
                          currencyCode: code,
                          baseCurrency: _boardBaseCurrency,
                        ),
                      ),
                    );
                    if (result != null && mounted) {
                      setState(() {
                        _fromCurrency = result['from'] ?? _fromCurrency;
                        _toCurrency = result['to'] ?? _toCurrency;
                        _tabController.index = 0;
                      });
                      _recalculate();
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 140,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Text(info.flag, style: const TextStyle(fontSize: 14)),
                                const SizedBox(width: 4),
                                Text(
                                  code,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                              ],
                            ),
                            InkWell(
                              onTap: () => _exchangeService.toggleFavorite(code),
                              child: const Icon(Icons.star, size: 14, color: Colors.amber),
                            ),
                          ],
                        ),
                        Text(
                          _formatRate(rate),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).primaryColor,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'vs $_boardBaseCurrency',
                          style: const TextStyle(fontSize: 10, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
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
