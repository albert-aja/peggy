import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/core/utils/currency_amount_helper.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';

/// Result returned from [AmountRangeFilterSheet].
class AmountRangeResult {
  final double? minAmount;
  final double? maxAmount;
  final String? label;

  const AmountRangeResult({
    this.minAmount,
    this.maxAmount,
    this.label,
  });

  bool get isCleared => minAmount == null && maxAmount == null;
}

/// Interactive modal sheet providing preset chips and an interactive RangeSlider
/// for filtering transactions and calendar agenda items by amount.
class AmountRangeFilterSheet extends StatefulWidget {
  final double? initialMin;
  final double? initialMax;
  final String? initialLabel;
  final String? currencyCode;

  const AmountRangeFilterSheet({
    super.key,
    this.initialMin,
    this.initialMax,
    this.initialLabel,
    this.currencyCode,
  });

  static Future<AmountRangeResult?> show(
    BuildContext context, {
    double? initialMin,
    double? initialMax,
    String? initialLabel,
    String? currencyCode,
  }) {
    return showModalBottomSheet<AmountRangeResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AmountRangeFilterSheet(
        initialMin: initialMin,
        initialMax: initialMax,
        initialLabel: initialLabel,
        currencyCode: currencyCode,
      ),
    );
  }

  @override
  State<AmountRangeFilterSheet> createState() => _AmountRangeFilterSheetState();
}

class _AmountRangeFilterSheetState extends State<AmountRangeFilterSheet> {
  late TextEditingController _minController;
  late TextEditingController _maxController;

  late String _currency;
  late List<CurrencyRangePreset> _presets;
  late ({double min, double max, int divisions}) _sliderConfig;

  double? _currentMin;
  double? _currentMax;
  String? _selectedPresetLabel;

  // RangeSlider value clamped between sliderConfig.min and sliderConfig.max
  late RangeValues _sliderValues;

  @override
  void initState() {
    super.initState();
    _currentMin = widget.initialMin;
    _currentMax = widget.initialMax;
    _selectedPresetLabel = widget.initialLabel;

    _minController = TextEditingController(
      text: _currentMin != null
          ? CurrencyAmountHelper.formatNominalPill(_currentMin!, widget.currencyCode ?? 'IDR')
          : '',
    );
    _maxController = TextEditingController(
      text: _currentMax != null
          ? CurrencyAmountHelper.formatNominalPill(_currentMax!, widget.currencyCode ?? 'IDR')
          : '',
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    _currency = widget.currencyCode ?? themeProvider.currency;
    _presets = CurrencyAmountHelper.getPresetRanges(_currency);
    _sliderConfig = CurrencyAmountHelper.getSliderConfig(_currency);

    final sMin = (_currentMin ?? _sliderConfig.min).clamp(_sliderConfig.min, _sliderConfig.max);
    final sMax = (_currentMax ?? _sliderConfig.max).clamp(_sliderConfig.min, _sliderConfig.max);
    _sliderValues = RangeValues(
      sMin <= sMax ? sMin : _sliderConfig.min,
      sMax >= sMin ? sMax : _sliderConfig.max,
    );
  }

  @override
  void dispose() {
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  void _onPresetSelected(CurrencyRangePreset preset) {
    HapticFeedback.selectionClick();
    setState(() {
      _currentMin = preset.min;
      _currentMax = preset.max;
      _selectedPresetLabel = preset.shortLabel;

      _minController.text = preset.min != null
          ? CurrencyAmountHelper.formatNominalPill(preset.min!, _currency)
          : '';
      _maxController.text = preset.max != null
          ? CurrencyAmountHelper.formatNominalPill(preset.max!, _currency)
          : '';

      final sMin = (preset.min ?? _sliderConfig.min).clamp(_sliderConfig.min, _sliderConfig.max);
      final sMax = (preset.max ?? _sliderConfig.max).clamp(_sliderConfig.min, _sliderConfig.max);
      _sliderValues = RangeValues(
        sMin <= sMax ? sMin : _sliderConfig.min,
        sMax >= sMin ? sMax : _sliderConfig.max,
      );
    });
  }

  void _clearRange() {
    HapticFeedback.lightImpact();
    setState(() {
      _currentMin = null;
      _currentMax = null;
      _selectedPresetLabel = null;
      _minController.clear();
      _maxController.clear();
      _sliderValues = RangeValues(_sliderConfig.min, _sliderConfig.max);
    });
  }

  void _onSliderChanged(RangeValues values) {
    setState(() {
      _sliderValues = values;
      _currentMin = values.start > _sliderConfig.min ? values.start : null;
      _currentMax = values.end < _sliderConfig.max ? values.end : null;

      _selectedPresetLabel = null; // custom slider selection
      _minController.text = _currentMin != null
          ? CurrencyAmountHelper.formatNominalPill(_currentMin!, _currency)
          : '';
      _maxController.text = _currentMax != null
          ? CurrencyAmountHelper.formatNominalPill(_currentMax!, _currency)
          : '';
    });
  }

  void _onMinInputChanged(String val) {
    final parsed = double.tryParse(val.replaceAll('.', '').replaceAll(',', '').trim());
    setState(() {
      _currentMin = parsed;
      _selectedPresetLabel = null;
      if (parsed != null && parsed <= _sliderConfig.max) {
        final newStart = parsed.clamp(_sliderConfig.min, _sliderValues.end);
        _sliderValues = RangeValues(newStart, _sliderValues.end);
      }
    });
  }

  void _onMaxInputChanged(String val) {
    final parsed = double.tryParse(val.replaceAll('.', '').replaceAll(',', '').trim());
    setState(() {
      _currentMax = parsed;
      _selectedPresetLabel = null;
      if (parsed != null && parsed >= _sliderConfig.min) {
        final newEnd = parsed.clamp(_sliderValues.start, _sliderConfig.max);
        _sliderValues = RangeValues(_sliderValues.start, newEnd);
      }
    });
  }

  void _apply() {
    HapticFeedback.mediumImpact();
    String? finalLabel = _selectedPresetLabel;
    if (finalLabel == null) {
      if (_currentMin != null && _currentMax != null) {
        finalLabel =
            '${CurrencyAmountHelper.formatAmount(_currentMin!, _currency, compact: true)} - ${CurrencyAmountHelper.formatAmount(_currentMax!, _currency, compact: true)}';
      } else if (_currentMin != null) {
        finalLabel = '> ${CurrencyAmountHelper.formatAmount(_currentMin!, _currency, compact: true)}';
      } else if (_currentMax != null) {
        finalLabel = '< ${CurrencyAmountHelper.formatAmount(_currentMax!, _currency, compact: true)}';
      }
    }

    Navigator.of(context).pop(
      AmountRangeResult(
        minAmount: _currentMin,
        maxAmount: _currentMax,
        label: finalLabel,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final symbol = CurrencyAmountHelper.getSymbol(_currency);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: theme.primaryColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(Icons.tune, color: theme.primaryColor, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Amount Range Filter',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                              ),
                            ),
                            Text(
                              'Filter by preset chips or slider ($symbol • $_currency)',
                              style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _clearRange,
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red.shade400,
                  ),
                  child: const Text('Reset'),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Preset Chips Section
                  Text(
                    'Quick Presets ($symbol)',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      // "All" chip
                      ActionChip(
                        key: const ValueKey('amount_preset_chip_all'),
                        label: const Text('All Amounts'),
                        avatar: Icon(
                          Icons.all_inclusive,
                          size: 16,
                          color: (_currentMin == null && _currentMax == null)
                              ? Colors.white
                              : Colors.grey[700],
                        ),
                        backgroundColor: (_currentMin == null && _currentMax == null)
                            ? theme.primaryColor
                            : (isDark ? Colors.grey[850] : Colors.grey[100]),
                        labelStyle: TextStyle(
                          color: (_currentMin == null && _currentMax == null)
                              ? Colors.white
                              : (isDark ? Colors.grey[200] : Colors.black87),
                          fontWeight: (_currentMin == null && _currentMax == null)
                              ? FontWeight.bold
                              : FontWeight.normal,
                          fontSize: 12,
                        ),
                        onPressed: _clearRange,
                      ),
                      // Dynamic preset chips based on currency
                      ..._presets.map((preset) {
                        final isSelected = _currentMin == preset.min && _currentMax == preset.max;
                        return ActionChip(
                          key: ValueKey('amount_preset_chip_${preset.shortLabel}'),
                          label: Text(preset.label),
                          backgroundColor: isSelected
                              ? theme.primaryColor
                              : (isDark ? Colors.grey[850] : Colors.grey[100]),
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : (isDark ? Colors.grey[200] : Colors.black87),
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            fontSize: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: isSelected ? theme.primaryColor : Colors.grey.withValues(alpha: 0.3),
                            ),
                          ),
                          onPressed: () => _onPresetSelected(preset),
                        );
                      }),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // 2. Interactive Range Slider Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Interactive Amount Slider',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.3,
                        ),
                      ),
                      Text(
                        '${CurrencyAmountHelper.formatAmount(_sliderValues.start, _currency, compact: true)} - ${CurrencyAmountHelper.formatAmount(_sliderValues.end, _currency, compact: true)}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: theme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  RangeSlider(
                    key: const ValueKey('amount_range_slider'),
                    values: _sliderValues,
                    min: _sliderConfig.min,
                    max: _sliderConfig.max,
                    divisions: _sliderConfig.divisions,
                    labels: RangeLabels(
                      CurrencyAmountHelper.formatAmount(_sliderValues.start, _currency, compact: true),
                      CurrencyAmountHelper.formatAmount(_sliderValues.end, _currency, compact: true),
                    ),
                    activeColor: theme.primaryColor,
                    inactiveColor: theme.primaryColor.withValues(alpha: 0.15),
                    onChanged: _onSliderChanged,
                  ),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        CurrencyAmountHelper.formatAmount(_sliderConfig.min, _currency, compact: true),
                        style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                      ),
                      Text(
                        '${CurrencyAmountHelper.formatAmount(_sliderConfig.max, _currency, compact: true)}+',
                        style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // 3. Exact Min & Max Number Inputs
                  const Text(
                    'Exact Amount Range',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const ValueKey('amount_range_min_input'),
                          controller: _minController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          onChanged: _onMinInputChanged,
                          decoration: InputDecoration(
                            labelText: 'Min Amount',
                            hintText: '0',
                            prefixText: '$symbol ',
                            filled: true,
                            fillColor: isDark ? Colors.grey.shade900 : Colors.grey.shade100,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Text('–', style: TextStyle(fontSize: 20, color: Colors.grey)),
                      ),
                      Expanded(
                        child: TextField(
                          key: const ValueKey('amount_range_max_input'),
                          controller: _maxController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          onChanged: _onMaxInputChanged,
                          decoration: InputDecoration(
                            labelText: 'Max Amount',
                            hintText: 'No limit',
                            prefixText: '$symbol ',
                            filled: true,
                            fillColor: isDark ? Colors.grey.shade900 : Colors.grey.shade100,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Bottom Action Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: ElevatedButton(
              key: const ValueKey('amount_range_apply_button'),
              onPressed: _apply,
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: const Text(
                'Apply Amount Filter',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
