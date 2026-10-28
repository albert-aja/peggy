import 'package:peggy/domain/services/peep_shield_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:peggy/core/utils/currency_amount_helper.dart';
import 'package:peggy/data/models/exchange_rate_data.dart';
import 'package:peggy/domain/services/currency_exchange_service.dart';

/// Result object returned when the user applies the currency conversion scratchpad.
class CurrencyConversionResult {
  final double foreignAmount;
  final String foreignCurrency;
  final double convertedAmount;
  final String targetCurrency;
  final double exchangeRate;
  final double bankFeePercent;
  final String? note;
  final bool appendToDescription;

  const CurrencyConversionResult({
    required this.foreignAmount,
    required this.foreignCurrency,
    required this.convertedAmount,
    required this.targetCurrency,
    required this.exchangeRate,
    this.bankFeePercent = 0.0,
    this.note,
    this.appendToDescription = true,
  });
}

/// Interactive modal bottom sheet providing a foreign expense conversion scratchpad.
/// Allows users to enter expenses in foreign currencies (e.g. SGD, USD, EUR, JPY)
/// and auto-convert to IDR (or the target pocket currency) using cached FX rates.
class CurrencyConversionScratchpadSheet extends StatefulWidget {
  final String targetCurrency;
  final String? initialForeignCurrency;
  final double? initialForeignAmount;
  final CurrencyExchangeService? exchangeService;

  const CurrencyConversionScratchpadSheet({
    super.key,
    this.targetCurrency = 'IDR',
    this.initialForeignCurrency,
    this.initialForeignAmount,
    this.exchangeService,
  });

  /// Opens the Currency Conversion Scratchpad modal bottom sheet.
  static Future<CurrencyConversionResult?> show(
    BuildContext context, {
    String targetCurrency = 'IDR',
    String? initialForeignCurrency,
    double? initialForeignAmount,
    CurrencyExchangeService? exchangeService,
  }) {
    return showModalBottomSheet<CurrencyConversionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => CurrencyConversionScratchpadSheet(
        targetCurrency: targetCurrency,
        initialForeignCurrency: initialForeignCurrency,
        initialForeignAmount: initialForeignAmount,
        exchangeService: exchangeService,
      ),
    );
  }

  @override
  State<CurrencyConversionScratchpadSheet> createState() =>
      _CurrencyConversionScratchpadSheetState();
}

class _CurrencyConversionScratchpadSheetState
    extends State<CurrencyConversionScratchpadSheet> {
  late final CurrencyExchangeService _exchangeService;
  late String _targetCurrency;
  late String _foreignCurrency;
  late TextEditingController _foreignAmountController;
  late TextEditingController _customRateController;

  bool _isLoading = true;
  bool _appendToDescription = true;
  bool _isCustomRateMode = false;
  double _bankFeePercent = 0.0;
  ExchangeRateData? _rateData;
  DateTime? _lastUpdated;

  static const List<String> _popularCurrencies = [
    'USD',
    'SGD',
    'EUR',
    'JPY',
    'MYR',
    'AUD',
    'GBP',
    'THB',
    'CNY',
  ];

  static const List<double> _bankFeeOptions = [0.0, 1.5, 2.0, 2.5, 3.5];

  @override
  void initState() {
    super.initState();
    _exchangeService = widget.exchangeService ?? CurrencyExchangeService();
    _targetCurrency = widget.targetCurrency.toUpperCase();

    // Default foreign currency: pick SGD or USD, ensuring not equal to target
    final preferred = widget.initialForeignCurrency?.toUpperCase() ??
        (_targetCurrency == 'USD' ? 'SGD' : 'USD');
    _foreignCurrency = preferred == _targetCurrency ? 'SGD' : preferred;

    final initialAmt = widget.initialForeignAmount;
    final initialText = (initialAmt != null && initialAmt > 0)
        ? (initialAmt % 1 == 0
            ? initialAmt.toInt().toString()
            : initialAmt.toString())
        : '';
    _foreignAmountController = TextEditingController(text: initialText);
    _customRateController = TextEditingController();

    _loadExchangeRates();
  }

  @override
  void dispose() {
    _foreignAmountController.dispose();
    _customRateController.dispose();
    super.dispose();
  }

  Future<void> _loadExchangeRates() async {
    try {
      final rates = await _exchangeService.getRates();
      if (mounted) {
        setState(() {
          _rateData = rates;
          _lastUpdated = rates.lastUpdated;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _rateData = _exchangeService.cachedRates;
          _isLoading = false;
        });
      }
    }
  }

  double get _currentEffectiveRate {
    if (_isCustomRateMode) {
      final custom = double.tryParse(_customRateController.text.trim().replaceAll(',', ''));
      if (custom != null && custom > 0) return custom;
    }
    return _exchangeService.getExchangeRate(_foreignCurrency, _targetCurrency);
  }

  double get _enteredForeignAmount {
    return double.tryParse(_foreignAmountController.text.trim().replaceAll(',', '')) ?? 0.0;
  }

  double get _calculatedBaseTargetAmount {
    return _enteredForeignAmount * _currentEffectiveRate;
  }

  double get _calculatedFeeAmount {
    if (_bankFeePercent <= 0) return 0.0;
    return _calculatedBaseTargetAmount * (_bankFeePercent / 100.0);
  }

  double get _finalConvertedAmount {
    return _calculatedBaseTargetAmount + _calculatedFeeAmount;
  }

  String _formatRate(double rate) {
    if (rate >= 100) {
      final fmt = NumberFormat('#,##0.##');
      return fmt.format(rate);
    } else if (rate >= 1) {
      return rate.toStringAsFixed(4);
    } else {
      return rate.toStringAsFixed(6);
    }
  }

  String _generateConversionNote() {
    final foreignAmt = _enteredForeignAmount;
    final isZeroDec = CurrencyAmountHelper.isZeroDecimal(_foreignCurrency);
    final amtStr = isZeroDec
        ? foreignAmt.toStringAsFixed(0)
        : (foreignAmt % 1 == 0
            ? foreignAmt.toInt().toString()
            : foreignAmt.toStringAsFixed(2));

    final rateStr = _formatRate(_currentEffectiveRate);
    final feeStr = _bankFeePercent > 0 ? ' + ${_bankFeePercent.toStringAsFixed(1)}% fee' : '';

    return 'Paid $_foreignCurrency $amtStr @ 1 $_foreignCurrency = $rateStr $_targetCurrency$feeStr';
  }

  void _addForeignIncrement(double delta) {
    HapticFeedback.lightImpact();
    final current = _enteredForeignAmount;
    final next = current + delta;
    final isZeroDec = CurrencyAmountHelper.isZeroDecimal(_foreignCurrency);
    setState(() {
      _foreignAmountController.text = isZeroDec
          ? next.toStringAsFixed(0)
          : (next % 1 == 0 ? next.toInt().toString() : next.toStringAsFixed(2));
      _foreignAmountController.selection = TextSelection.fromPosition(
        TextPosition(offset: _foreignAmountController.text.length),
      );
    });
  }

  void _applyResult() {
    final foreignAmt = _enteredForeignAmount;
    if (foreignAmt <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid foreign amount greater than 0.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    HapticFeedback.selectionClick();
    final result = CurrencyConversionResult(
      foreignAmount: foreignAmt,
      foreignCurrency: _foreignCurrency,
      convertedAmount: _finalConvertedAmount,
      targetCurrency: _targetCurrency,
      exchangeRate: _currentEffectiveRate,
      bankFeePercent: _bankFeePercent,
      note: _generateConversionNote(),
      appendToDescription: _appendToDescription,
    );

    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.primaryColor;
    final foreignSymbol = CurrencyAmountHelper.getSymbol(_foreignCurrency);
    final targetSymbol = CurrencyAmountHelper.getSymbol(_targetCurrency);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E222A) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag handle
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 8),
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey[700] : Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.currency_exchange_rounded,
                        color: primary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Currency Conversion Scratchpad',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Auto-converts foreign expense into $_targetCurrency',
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark ? Colors.grey[400] : Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),

              const Divider(height: 1),

              // Rate status banner
              _buildRateStatusBanner(isDark, primary),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Foreign Currency Selector Title & Dropdown
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Source Foreign Currency',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.grey[300] : Colors.grey[700],
                          ),
                        ),
                        _buildAllCurrenciesDropdown(isDark),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Quick Foreign Currency Chips
                    _buildPopularCurrencyChips(isDark, primary),
                    const SizedBox(height: 14),

                    // Foreign Amount Input Field
                    TextField(
                      key: const ValueKey('scratchpad_foreign_amount_field'),
                      controller: _foreignAmountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Foreign Expense Amount ($_foreignCurrency)',
                        hintText: 'e.g. 12.50 or 25',
                        prefixText: '$foreignSymbol ',
                        prefixStyle: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: primary,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        suffixIcon: _foreignAmountController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _foreignAmountController.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Quick Increment Buttons
                    _buildQuickIncrementPills(isDark, primary),
                    const SizedBox(height: 14),

                    // Bank FX Markup / Card Fee Section
                    _buildBankFeeSelector(isDark, primary),
                    const SizedBox(height: 14),

                    // Custom Rate Override Toggle
                    _buildCustomRateToggle(isDark, primary),
                    const SizedBox(height: 14),

                    // Live Converted Result Card
                    _buildConversionResultCard(isDark, primary, targetSymbol),
                    const SizedBox(height: 12),

                    // Append to Description Toggle
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.grey[850] : Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark ? Colors.grey[800]! : Colors.grey[300]!,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.note_alt_outlined,
                            size: 18,
                            color: primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Add note to description',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  _generateConversionNote(),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          Switch.adaptive(
                            key: const ValueKey('scratchpad_append_description_switch'),
                            value: _appendToDescription,
                            onChanged: (val) {
                              setState(() => _appendToDescription = val);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Action Buttons
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            key: const ValueKey('apply_scratchpad_button'),
                            onPressed: _applyResult,
                            icon: const Icon(Icons.check_circle_outline, size: 18),
                            label: Text(
                              'Apply $targetSymbol${CurrencyAmountHelper.formatAmount(_finalConvertedAmount, _targetCurrency, includeSymbol: false)}',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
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
      ),
    );
  }

  Widget _buildRateStatusBanner(bool isDark, Color primary) {
    final rate = _currentEffectiveRate;
    final rateStr = _formatRate(rate);
    final invRate = rate > 0 ? (1.0 / rate) : 0.0;
    final invRateStr = _formatRate(invRate);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: isDark ? const Color(0xFF13171F) : Colors.blueGrey.shade50,
      child: Row(
        children: [
          Icon(
            Icons.sync_rounded,
            size: 14,
            color: primary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '1 $_foreignCurrency = $rateStr $_targetCurrency • (1 $_targetCurrency = $invRateStr $_foreignCurrency)',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.blueGrey[200] : Colors.blueGrey[800],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.bolt, size: 12, color: Colors.green),
                Text(
                  _rateData?.provider == 'Offline Baseline' ? 'Baseline' : 'Cached FX',
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPopularCurrencyChips(bool isDark, Color primary) {
    final available = _popularCurrencies.where((c) => c != _targetCurrency).toList();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: available.map((code) {
          final isSelected = _foreignCurrency == code;
          final info = _exchangeService.getCurrencyInfo(code);

          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
              key: ValueKey('scratchpad_chip_$code'),
              avatar: Text(info.flag, style: const TextStyle(fontSize: 14)),
              label: Text(
                code,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected
                      ? Colors.white
                      : (isDark ? Colors.grey[300] : Colors.black87),
                ),
              ),
              selected: isSelected,
              selectedColor: primary,
              backgroundColor: isDark ? Colors.grey[850] : Colors.grey[200],
              padding: const EdgeInsets.symmetric(horizontal: 4),
              visualDensity: VisualDensity.compact,
              onSelected: (val) {
                if (val) {
                  HapticFeedback.selectionClick();
                  setState(() => _foreignCurrency = code);
                }
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildAllCurrenciesDropdown(bool isDark) {
    final all = CurrencyExchangeService.supportedCurrencies
        .where((c) => c.code != _targetCurrency)
        .toList();

    return DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: all.any((c) => c.code == _foreignCurrency) ? _foreignCurrency : null,
        hint: const Text('More Currencies', style: TextStyle(fontSize: 11)),
        isDense: true,
        style: TextStyle(
          fontSize: 11,
          color: isDark ? Colors.white : Colors.black87,
        ),
        dropdownColor: isDark ? const Color(0xFF262C36) : Colors.white,
        items: all.map((info) {
          return DropdownMenuItem<String>(
            value: info.code,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(info.flag, style: const TextStyle(fontSize: 13)),
                const SizedBox(width: 6),
                Text(
                  '${info.code} - ${info.name}',
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ),
          );
        }).toList(),
        onChanged: (val) {
          if (val != null) {
            HapticFeedback.selectionClick();
            setState(() => _foreignCurrency = val);
          }
        },
      ),
    );
  }

  Widget _buildQuickIncrementPills(bool isDark, Color primary) {
    final isZeroDec = CurrencyAmountHelper.isZeroDecimal(_foreignCurrency);
    final increments = isZeroDec
        ? [500.0, 1000.0, 5000.0, 10000.0, 50000.0]
        : [5.0, 10.0, 20.0, 50.0, 100.0];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: increments.map((delta) {
          final label = isZeroDec
              ? '+${PeepMask.fmt(NumberFormat('#,##0'), delta)}'
              : '+${delta.toInt()}';

          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ActionChip(
              key: ValueKey('scratchpad_inc_${delta.toInt()}'),
              label: Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.grey[300] : Colors.grey[800],
                ),
              ),
              backgroundColor: isDark ? Colors.grey[800] : Colors.grey[200],
              padding: const EdgeInsets.symmetric(horizontal: 4),
              visualDensity: VisualDensity.compact,
              onPressed: () => _addForeignIncrement(delta),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBankFeeSelector(bool isDark, Color primary) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(
                  Icons.credit_card_outlined,
                  size: 14,
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                ),
                const SizedBox(width: 4),
                Text(
                  'Card FX Fee / Bank Markup (Optional)',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.grey[300] : Colors.grey[700],
                  ),
                ),
              ],
            ),
            if (_bankFeePercent > 0)
              Text(
                '+$_bankFeePercent%',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: primary,
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _bankFeeOptions.map((fee) {
              final isSelected = _bankFeePercent == fee;
              final label = fee == 0.0 ? 'None (0%)' : '+${fee.toStringAsFixed(1)}%';

              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  key: ValueKey('scratchpad_fee_${fee.toString().replaceAll('.', '_')}'),
                  label: Text(
                    label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected
                          ? Colors.white
                          : (isDark ? Colors.grey[300] : Colors.black87),
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: primary,
                  backgroundColor: isDark ? Colors.grey[850] : Colors.grey[200],
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  visualDensity: VisualDensity.compact,
                  onSelected: (val) {
                    if (val) {
                      HapticFeedback.selectionClick();
                      setState(() => _bankFeePercent = fee);
                    }
                  },
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildCustomRateToggle(bool isDark, Color primary) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () {
            setState(() {
              _isCustomRateMode = !_isCustomRateMode;
              if (_isCustomRateMode && _customRateController.text.isEmpty) {
                _customRateController.text = _formatRate(
                  _exchangeService.getExchangeRate(_foreignCurrency, _targetCurrency),
                );
              }
            });
          },
          child: Row(
            children: [
              Icon(
                _isCustomRateMode ? Icons.check_box : Icons.check_box_outline_blank,
                size: 16,
                color: _isCustomRateMode ? primary : Colors.grey,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Override with custom rate (e.g. cash money changer rate)',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.grey[300] : Colors.grey[700],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_isCustomRateMode) ...[
          const SizedBox(height: 6),
          TextField(
            key: const ValueKey('scratchpad_custom_rate_field'),
            controller: _customRateController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontSize: 13),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              isDense: true,
              labelText: 'Custom Exchange Rate (1 $_foreignCurrency = ? $_targetCurrency)',
              hintText: 'e.g. 11850',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildConversionResultCard(bool isDark, Color primary, String targetSymbol) {
    final foreignAmt = _enteredForeignAmount;
    final baseConverted = _calculatedBaseTargetAmount;
    final totalConverted = _finalConvertedAmount;
    final isTargetZeroDec = CurrencyAmountHelper.isZeroDecimal(_targetCurrency);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF262D38) : const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? primary.withValues(alpha: 0.3) : const Color(0xFF86EFAC),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'CONVERTED LEDGER AMOUNT',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.6,
                  color: isDark ? Colors.tealAccent : const Color(0xFF15803D),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$_foreignCurrency ➔ $_targetCurrency',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                targetSymbol,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  CurrencyAmountHelper.formatAmount(
                    totalConverted,
                    _targetCurrency,
                    includeSymbol: false,
                  ),
                  key: const ValueKey('scratchpad_converted_amount_text'),
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF15803D),
                  ),
                ),
              ),
            ],
          ),
          if (_bankFeePercent > 0 && foreignAmt > 0) ...[
            const SizedBox(height: 4),
            Text(
              'Base: $targetSymbol${CurrencyAmountHelper.formatAmount(baseConverted, _targetCurrency, includeSymbol: false)} + Fee ($_bankFeePercent%): $targetSymbol${CurrencyAmountHelper.formatAmount(_calculatedFeeAmount, _targetCurrency, includeSymbol: false)}',
              style: TextStyle(
                fontSize: 10,
                color: isDark ? Colors.grey[400] : Colors.grey[600],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
