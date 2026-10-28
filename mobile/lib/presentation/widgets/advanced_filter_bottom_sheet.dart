import 'package:flutter/material.dart';
import 'package:peggy/presentation/widgets/master_data_icon.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/core/utils/currency_amount_helper.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/data/models/category.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/transaction_search_filter.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';

class AdvancedFilterBottomSheet extends StatefulWidget {
  final TransactionSearchFilter initialFilter;
  final Function(TransactionSearchFilter) onApply;
  final Function(TransactionSearchFilter)? onSaveSearch;
  final ValueChanged<TransactionSearchFilter>? onReset;

  const AdvancedFilterBottomSheet({
    super.key,
    required this.initialFilter,
    required this.onApply,
    this.onSaveSearch,
    this.onReset,
  });

  static Future<TransactionSearchFilter?> show(
    BuildContext context, {
    required TransactionSearchFilter initialFilter,
    Function(TransactionSearchFilter)? onSaveSearch,
    ValueChanged<TransactionSearchFilter>? onReset,
  }) {
    return showModalBottomSheet<TransactionSearchFilter>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AdvancedFilterBottomSheet(
        initialFilter: initialFilter,
        onApply: (filter) => Navigator.of(ctx).pop(filter),
        onSaveSearch: onSaveSearch,
        onReset: onReset,
      ),
    );
  }

  @override
  State<AdvancedFilterBottomSheet> createState() =>
      _AdvancedFilterBottomSheetState();
}

class _AdvancedFilterBottomSheetState extends State<AdvancedFilterBottomSheet> {
  late TextEditingController _merchantController;
  late TextEditingController _notesController;
  late TextEditingController _minAmountController;
  late TextEditingController _maxAmountController;

  late TransactionType? _type;
  late String? _status;
  late DateTime? _startDate;
  late DateTime? _endDate;
  late Set<String> _selectedCategories;
  late int? _selectedPocketId;
  late PocketType? _pocketType;
  late bool? _hasReceipt;
  late SearchSortOption _sortBy;

  final PocketService _pocketService = PocketService();
  List<Pocket> _pockets = [];
  final List<Category> _allCategories = CategoryManager.getAllCategories();

  @override
  void initState() {
    super.initState();
    final f = widget.initialFilter;
    _merchantController = TextEditingController(text: f.merchant ?? '');
    _notesController = TextEditingController(text: f.notes ?? '');
    _minAmountController = TextEditingController(
      text: f.minAmount != null ? f.minAmount!.toStringAsFixed(0) : '',
    );
    _maxAmountController = TextEditingController(
      text: f.maxAmount != null ? f.maxAmount!.toStringAsFixed(0) : '',
    );

    _type = f.type;
    _status = f.status;
    _startDate = f.startDate;
    _endDate = f.endDate;
    _selectedCategories = Set<String>.from(f.categories);
    _selectedPocketId = f.pocketId;
    _pocketType = f.pocketType;
    _hasReceipt = f.hasReceipt;
    _sortBy = f.sortBy;

    _pockets = _pocketService.getAll();
  }

  @override
  void dispose() {
    _merchantController.dispose();
    _notesController.dispose();
    _minAmountController.dispose();
    _maxAmountController.dispose();
    super.dispose();
  }

  TransactionSearchFilter _buildCurrentFilter() {
    final merchant = _merchantController.text.trim();
    final notes = _notesController.text.trim();
    final minAmount = double.tryParse(
      _minAmountController.text.trim().replaceAll(',', ''),
    );
    final maxAmount = double.tryParse(
      _maxAmountController.text.trim().replaceAll(',', ''),
    );

    return widget.initialFilter.copyWith(
      merchant: merchant.isNotEmpty ? merchant : null,
      clearMerchant: merchant.isEmpty,
      notes: notes.isNotEmpty ? notes : null,
      clearNotes: notes.isEmpty,
      minAmount: minAmount,
      clearMinAmount: minAmount == null,
      maxAmount: maxAmount,
      clearMaxAmount: maxAmount == null,
      startDate: _startDate,
      clearStartDate: _startDate == null,
      endDate: _endDate,
      clearEndDate: _endDate == null,
      categories: _selectedCategories,
      clearCategories: _selectedCategories.isEmpty,
      pocketId: _selectedPocketId,
      clearPocketId: _selectedPocketId == null,
      pocketType: _pocketType,
      clearPocketType: _pocketType == null,
      hasReceipt: _hasReceipt,
      clearHasReceipt: _hasReceipt == null,
      type: _type,
      clearType: _type == null,
      status: _status,
      clearStatus: _status == null,
      sortBy: _sortBy,
    );
  }

  void _resetAll() {
    final previousFilter = _buildCurrentFilter();
    if (previousFilter.isActive ||
        previousFilter.sortBy != SearchSortOption.dateDesc) {
      widget.onReset?.call(previousFilter);
    }

    setState(() {
      _merchantController.clear();
      _notesController.clear();
      _minAmountController.clear();
      _maxAmountController.clear();
      _type = null;
      _status = null;
      _startDate = null;
      _endDate = null;
      _selectedCategories.clear();
      _selectedPocketId = null;
      _pocketType = null;
      _hasReceipt = null;
      _sortBy = SearchSortOption.dateDesc;
    });
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final initialRange = DateTimeRange(
      start: _startDate ?? now.subtract(const Duration(days: 30)),
      end: _endDate ?? now,
    );

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDateRange: initialRange,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Theme.of(context).primaryColor,
              onPrimary: Colors.white,
              surface: Theme.of(context).cardColor,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
    }
  }

  void _setDatePreset(String preset) {
    final now = DateTime.now();
    setState(() {
      switch (preset) {
        case 'today':
          _startDate = DateTime(now.year, now.month, now.day);
          _endDate = DateTime(now.year, now.month, now.day);
          break;
        case 'week':
          _startDate = now.subtract(Duration(days: now.weekday - 1));
          _endDate = now;
          break;
        case 'month':
          _startDate = DateTime(now.year, now.month, 1);
          _endDate = DateTime(now.year, now.month + 1, 0);
          break;
        case 'last_month':
          _startDate = DateTime(now.year, now.month - 1, 1);
          _endDate = DateTime(now.year, now.month, 0);
          break;
        case 'all':
          _startDate = null;
          _endDate = null;
          break;
      }
    });
  }

  void _setAmountPreset(double? min, double? max) {
    setState(() {
      _minAmountController.text = min != null ? min.toStringAsFixed(0) : '';
      _maxAmountController.text = max != null ? max.toStringAsFixed(0) : '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final themeProvider = Provider.of<ThemeProvider>(context);
    final currency = themeProvider.currency;
    final symbol = CurrencyAmountHelper.getSymbol(currency);
    final presets = CurrencyAmountHelper.getPresetRanges(currency);
    final sliderConfig = CurrencyAmountHelper.getSliderConfig(currency);

    final currentMin = double.tryParse(
      _minAmountController.text.trim().replaceAll(',', ''),
    );
    final currentMax = double.tryParse(
      _maxAmountController.text.trim().replaceAll(',', ''),
    );

    final sMin = (currentMin ?? sliderConfig.min).clamp(
      sliderConfig.min,
      sliderConfig.max,
    );
    final sMax = (currentMax ?? sliderConfig.max).clamp(
      sliderConfig.min,
      sliderConfig.max,
    );
    final activeSliderRange = RangeValues(
      sMin <= sMax ? sMin : sliderConfig.min,
      sMax >= sMin ? sMax : sliderConfig.max,
    );

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.35),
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
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: theme.primaryColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.tune,
                        color: theme.primaryColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Filter Transactions',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: _resetAll,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Reset All'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red.shade400,
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Scrollable filter criteria
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Merchant search
                  _buildSectionHeader('Merchant / Store', Icons.storefront),
                  const SizedBox(height: 8),
                  TextField(
                    key: const ValueKey('filter_merchant_input'),
                    controller: _merchantController,
                    decoration: InputDecoration(
                      hintText: 'e.g. Starbucks, Indomaret, PLN...',
                      prefixIcon: const Icon(Icons.store, size: 20),
                      suffixIcon: _merchantController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () =>
                                  setState(() => _merchantController.clear()),
                            )
                          : null,
                      filled: true,
                      fillColor: isDark
                          ? Colors.grey.shade900
                          : Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 2. Notes / Memo search
                  _buildSectionHeader(
                    'Notes & Description',
                    Icons.description_outlined,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    key: const ValueKey('filter_notes_input'),
                    controller: _notesController,
                    decoration: InputDecoration(
                      hintText: 'e.g. dinner with team, correction...',
                      prefixIcon: const Icon(Icons.notes, size: 20),
                      suffixIcon: _notesController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () =>
                                  setState(() => _notesController.clear()),
                            )
                          : null,
                      filled: true,
                      fillColor: isDark
                          ? Colors.grey.shade900
                          : Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 3. Amount Range
                  _buildSectionHeader(
                    'Amount Range ($symbol • $currency)',
                    Icons.attach_money,
                  ),
                  const SizedBox(height: 8),
                  RangeSlider(
                    key: const ValueKey('advanced_filter_amount_slider'),
                    values: activeSliderRange,
                    min: sliderConfig.min,
                    max: sliderConfig.max,
                    divisions: sliderConfig.divisions,
                    labels: RangeLabels(
                      CurrencyAmountHelper.formatAmount(
                        activeSliderRange.start,
                        currency,
                        compact: true,
                      ),
                      CurrencyAmountHelper.formatAmount(
                        activeSliderRange.end,
                        currency,
                        compact: true,
                      ),
                    ),
                    activeColor: theme.primaryColor,
                    inactiveColor: theme.primaryColor.withOpacity(0.15),
                    onChanged: (vals) {
                      setState(() {
                        _minAmountController.text =
                            vals.start > sliderConfig.min
                            ? vals.start.toStringAsFixed(0)
                            : '';
                        _maxAmountController.text = vals.end < sliderConfig.max
                            ? vals.end.toStringAsFixed(0)
                            : '';
                      });
                    },
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const ValueKey('filter_min_amount_input'),
                          controller: _minAmountController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Min Amount',
                            hintText: '0',
                            prefixText: '$symbol ',
                            filled: true,
                            fillColor: isDark
                                ? Colors.grey.shade900
                                : Colors.grey.shade100,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          '–',
                          style: TextStyle(fontSize: 20, color: Colors.grey),
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          key: const ValueKey('filter_max_amount_input'),
                          controller: _maxAmountController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Max Amount',
                            hintText: 'No limit',
                            prefixText: '$symbol ',
                            filled: true,
                            fillColor: isDark
                                ? Colors.grey.shade900
                                : Colors.grey.shade100,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Quick amount presets
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildPresetChip(
                          'Any',
                          () => _setAmountPreset(null, null),
                        ),
                        ...presets.map(
                          (p) => _buildPresetChip(
                            p.label,
                            () => _setAmountPreset(p.min, p.max),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 4. Date Range
                  _buildSectionHeader(
                    'Date Range',
                    Icons.calendar_today_outlined,
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    key: const ValueKey('filter_date_range_button'),
                    onTap: _pickDateRange,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.grey.shade900
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: (_startDate != null || _endDate != null)
                              ? theme.primaryColor
                              : Colors.transparent,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.date_range,
                            size: 20,
                            color: (_startDate != null || _endDate != null)
                                ? theme.primaryColor
                                : Colors.grey,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              (_startDate != null && _endDate != null)
                                  ? '${DateFormat('MMM dd, yyyy').format(_startDate!)} – ${DateFormat('MMM dd, yyyy').format(_endDate!)}'
                                  : (_startDate != null
                                        ? 'From ${DateFormat('MMM dd, yyyy').format(_startDate!)}'
                                        : 'All time date range'),
                              style: TextStyle(
                                fontWeight:
                                    (_startDate != null || _endDate != null)
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                                color: (_startDate != null || _endDate != null)
                                    ? theme.primaryColor
                                    : null,
                              ),
                            ),
                          ),
                          if (_startDate != null || _endDate != null)
                            IconButton(
                              icon: const Icon(Icons.close, size: 16),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () => setState(() {
                                _startDate = null;
                                _endDate = null;
                              }),
                            )
                          else
                            const Icon(
                              Icons.chevron_right,
                              size: 20,
                              color: Colors.grey,
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Quick date presets
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildPresetChip(
                          'All Time',
                          () => _setDatePreset('all'),
                        ),
                        _buildPresetChip(
                          'Today',
                          () => _setDatePreset('today'),
                        ),
                        _buildPresetChip(
                          'This Week',
                          () => _setDatePreset('week'),
                        ),
                        _buildPresetChip(
                          'This Month',
                          () => _setDatePreset('month'),
                        ),
                        _buildPresetChip(
                          'Last Month',
                          () => _setDatePreset('last_month'),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 5. Transaction Type
                  _buildSectionHeader('Transaction Type', Icons.swap_horiz),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _buildChoicePill(
                          label: 'All Types',
                          isSelected: _type == null,
                          onTap: () => setState(() => _type = null),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildChoicePill(
                          label: 'Income',
                          icon: Icons.arrow_downward,
                          activeColor: Colors.green,
                          isSelected: _type == TransactionType.income,
                          onTap: () =>
                              setState(() => _type = TransactionType.income),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildChoicePill(
                          label: 'Expense',
                          icon: Icons.arrow_upward,
                          activeColor: Colors.red,
                          isSelected: _type == TransactionType.expense,
                          onTap: () =>
                              setState(() => _type = TransactionType.expense),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // 6. Status (Reconciliation & Support)
                  _buildSectionHeader(
                    'Status (Reconciliation & Audit)',
                    Icons.verified_outlined,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildChoicePill(
                        label: 'All Statuses',
                        isSelected: _status == null,
                        onTap: () => setState(() => _status = null),
                      ),
                      _buildChoicePill(
                        label: 'Completed',
                        icon: Icons.check_circle_outline,
                        activeColor: Colors.teal,
                        isSelected: _status == 'completed',
                        onTap: () => setState(() => _status = 'completed'),
                      ),
                      _buildChoicePill(
                        label: 'Voided / Cancelled',
                        icon: Icons.cancel_outlined,
                        activeColor: Colors.orange.shade800,
                        isSelected: _status == 'voided',
                        onTap: () => setState(() => _status = 'voided'),
                      ),
                      _buildChoicePill(
                        label: 'Pending Sync',
                        icon: Icons.schedule,
                        activeColor: Colors.amber.shade800,
                        isSelected: _status == 'pending',
                        onTap: () => setState(() => _status = 'pending'),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // 7. Pocket Filter
                  if (_pockets.isNotEmpty) ...[
                    _buildSectionHeader(
                      'Pocket / Account',
                      Icons.wallet_outlined,
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          FilterChip(
                            label: const Text('All Pockets'),
                            selected: _selectedPocketId == null,
                            onSelected: (_) =>
                                setState(() => _selectedPocketId = null),
                          ),
                          const SizedBox(width: 8),
                          ..._pockets.map((p) {
                            final pId = int.tryParse(p.id);
                            final isSelected = _selectedPocketId == pId;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                avatar: Icon(
                                  p.type == PocketType.cash
                                      ? Icons.payments
                                      : (p.type == PocketType.bank
                                            ? Icons.account_balance
                                            : Icons.smartphone),
                                  size: 16,
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.grey.shade700,
                                ),
                                label: Text(p.name),
                                selected: isSelected,
                                onSelected: (_) => setState(() {
                                  _selectedPocketId = isSelected ? null : pId;
                                }),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // 7b. Pocket Type / Payment Method Filter
                  _buildSectionHeader(
                    'Pocket Type / Payment Method',
                    Icons.account_balance_wallet_outlined,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildChoicePill(
                        label: 'All Types',
                        isSelected: _pocketType == null,
                        onTap: () => setState(() => _pocketType = null),
                      ),
                      _buildChoicePill(
                        label: l10n?.pocketTypeCash ?? 'Cash',
                        icon: Icons.payments_outlined,
                        activeColor: const Color(0xFF059669),
                        isSelected: _pocketType == PocketType.cash,
                        onTap: () => setState(() => _pocketType = PocketType.cash),
                      ),
                      _buildChoicePill(
                        label: l10n?.pocketTypeBank ?? 'Bank Accounts',
                        icon: Icons.account_balance,
                        activeColor: const Color(0xFF2563EB),
                        isSelected: _pocketType == PocketType.bank,
                        onTap: () => setState(() => _pocketType = PocketType.bank),
                      ),
                      _buildChoicePill(
                        label: l10n?.pocketTypeEwallet ?? 'E-Wallets',
                        icon: Icons.smartphone,
                        activeColor: const Color(0xFF7C3AED),
                        isSelected: _pocketType == PocketType.ewallet,
                        onTap: () => setState(() => _pocketType = PocketType.ewallet),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // 7c. Receipt / Attachment Filter
                  _buildSectionHeader(
                    'Receipt / Proof of Payment',
                    Icons.receipt_long,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _buildChoicePill(
                          label: 'All',
                          isSelected: _hasReceipt == null,
                          onTap: () => setState(() => _hasReceipt = null),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildChoicePill(
                          label: l10n?.filterHasReceipt ?? 'With Receipt',
                          icon: Icons.receipt_long,
                          activeColor: Theme.of(context).primaryColor,
                          isSelected: _hasReceipt == true,
                          onTap: () => setState(() => _hasReceipt = true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // 8. Categories (Multi-select)
                  _buildSectionHeader('Categories', Icons.category_outlined),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilterChip(
                        label: const Text('All Categories'),
                        selected: _selectedCategories.isEmpty,
                        onSelected: (_) =>
                            setState(() => _selectedCategories.clear()),
                      ),
                      ..._allCategories.map((cat) {
                        final isSelected = _selectedCategories.contains(cat.id);
                        return FilterChip(
                          avatar: CategoryIcon(
                            category: cat,
                            size: 16,
                            color: isSelected ? Colors.white : cat.color,
                          ),
                          label: Text(
                            l10n != null ? cat.getName(l10n) : cat.id,
                          ),
                          selected: isSelected,
                          onSelected: (val) {
                            setState(() {
                              if (val) {
                                _selectedCategories.add(cat.id);
                              } else {
                                _selectedCategories.remove(cat.id);
                              }
                            });
                          },
                        );
                      }),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // 9. Sorting
                  _buildSectionHeader('Sort Results By', Icons.sort),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<SearchSortOption>(
                    value: _sortBy,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: isDark
                          ? Colors.grey.shade900
                          : Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: SearchSortOption.values.map((opt) {
                      return DropdownMenuItem(
                        value: opt,
                        child: Text(opt.label),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _sortBy = val);
                    },
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),

          // Bottom action buttons
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            decoration: BoxDecoration(
              color: theme.cardColor,
              border: Border(
                top: BorderSide(color: Colors.grey.withOpacity(0.2)),
              ),
            ),
            child: Row(
              children: [
                if (widget.onSaveSearch != null)
                  Expanded(
                    flex: 1,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        final filter = _buildCurrentFilter();
                        widget.onSaveSearch!(filter);
                      },
                      icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                      label: const Text('Save Search'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                if (widget.onSaveSearch != null) const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    key: const ValueKey('filter_apply_button'),
                    onPressed: () {
                      final filter = _buildCurrentFilter();
                      widget.onApply(filter);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Apply Filters',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade600),
        const SizedBox(width: 6),
        Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade700,
          ),
        ),
      ],
    );
  }

  Widget _buildPresetChip(String label, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ActionChip(
        label: Text(label, style: const TextStyle(fontSize: 11)),
        visualDensity: VisualDensity.compact,
        onPressed: onTap,
      ),
    );
  }

  Widget _buildChoicePill({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    IconData? icon,
    Color? activeColor,
  }) {
    final theme = Theme.of(context);
    final color = activeColor ?? theme.primaryColor;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withOpacity(0.12)
              : Colors.grey.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: isSelected ? color : Colors.grey),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? color : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
