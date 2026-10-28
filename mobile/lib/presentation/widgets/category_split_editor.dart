import 'package:peggy/domain/services/peep_shield_service.dart';
import 'package:flutter/material.dart';
import 'package:peggy/presentation/widgets/master_data_icon.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/data/models/category.dart';
import 'package:peggy/data/models/transaction_category_split.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';

/// Interactive editor for splitting a single transaction across multiple categories.
/// E.g. A Rp 600.000 supermarket bill split into Groceries (Rp 350.000), Toiletries (Rp 150.000), Snacks (Rp 100.000).
class CategorySplitEditor extends StatefulWidget {
  final double totalAmount;
  final String currencySymbol;
  final List<TransactionCategorySplit> initialSplits;
  final ValueChanged<List<TransactionCategorySplit>> onSplitsChanged;
  final List<Category> availableCategories;

  const CategorySplitEditor({
    super.key,
    required this.totalAmount,
    required this.currencySymbol,
    required this.initialSplits,
    required this.onSplitsChanged,
    required this.availableCategories,
  });

  @override
  State<CategorySplitEditor> createState() => _CategorySplitEditorState();
}

class _CategorySplitEditorState extends State<CategorySplitEditor> {
  late List<_SplitDraftItem> _items;

  @override
  void initState() {
    super.initState();
    _initDraftItems();
  }

  @override
  void didUpdateWidget(covariant CategorySplitEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.totalAmount != widget.totalAmount && _items.isNotEmpty) {
      // Re-trigger balance calculation without resetting user inputs
      setState(() {});
    }
  }

  void _initDraftItems() {
    if (widget.initialSplits.isNotEmpty) {
      _items = widget.initialSplits.map((s) {
        return _SplitDraftItem(
          id: s.id,
          categoryId: s.category,
          amountController: TextEditingController(
            text: s.amount > 0 ? PeepMask.fmt(NumberFormat('#,###'), s.amount) : '',
          ),
          noteController: TextEditingController(text: s.note ?? ''),
          subcategoryId: s.subcategoryId,
        );
      }).toList();
    } else {
      // Initialize with 2 default draft items
      final cat1 = widget.availableCategories.isNotEmpty
          ? widget.availableCategories.firstWhere((c) => c.id != 'split', orElse: () => widget.availableCategories.first).id
          : 'food';
      final cat2 = widget.availableCategories.length > 1
          ? widget.availableCategories.firstWhere((c) => c.id != 'split' && c.id != cat1, orElse: () => widget.availableCategories.last).id
          : 'shopping';

      final half = widget.totalAmount > 0 ? (widget.totalAmount / 2.0).roundToDouble() : 0.0;
      final remainder = widget.totalAmount - half;

      _items = [
        _SplitDraftItem(
          id: const Uuid().v4(),
          categoryId: cat1,
          amountController: TextEditingController(
            text: half > 0 ? PeepMask.fmt(NumberFormat('#,###'), half) : '',
          ),
          noteController: TextEditingController(),
        ),
        _SplitDraftItem(
          id: const Uuid().v4(),
          categoryId: cat2,
          amountController: TextEditingController(
            text: remainder > 0 ? PeepMask.fmt(NumberFormat('#,###'), remainder) : '',
          ),
          noteController: TextEditingController(),
        ),
      ];
    }
    _notifyParent();
  }

  @override
  void dispose() {
    for (final item in _items) {
      item.amountController.dispose();
      item.noteController.dispose();
    }
    super.dispose();
  }

  double _parseAmount(String text) {
    final sanitized = text.replaceAll(',', '').replaceAll('.', '').trim();
    return double.tryParse(sanitized) ?? 0.0;
  }

  double get _allocatedTotal {
    return _items.fold(0.0, (sum, item) => sum + _parseAmount(item.amountController.text));
  }

  double get _difference => widget.totalAmount - _allocatedTotal;

  void _notifyParent() {
    final splits = _items.map((item) {
      return TransactionCategorySplit(
        id: item.id,
        transactionId: '',
        category: item.categoryId,
        amount: _parseAmount(item.amountController.text),
        note: item.noteController.text.trim().isNotEmpty ? item.noteController.text.trim() : null,
        subcategoryId: item.subcategoryId,
      );
    }).toList();
    widget.onSplitsChanged(splits);
  }

  void _addSplitLine() {
    HapticFeedback.lightImpact();
    final usedCats = _items.map((i) => i.categoryId).toSet();
    final nextCat = widget.availableCategories.firstWhere(
      (c) => c.id != 'split' && !usedCats.contains(c.id),
      orElse: () => widget.availableCategories.isNotEmpty ? widget.availableCategories.first : Category(id: 'other', icon: Icons.category, color: Colors.grey),
    );

    final remaining = _difference > 0 ? _difference : 0.0;

    setState(() {
      _items.add(_SplitDraftItem(
        id: const Uuid().v4(),
        categoryId: nextCat.id,
        amountController: TextEditingController(
          text: remaining > 0 ? PeepMask.fmt(NumberFormat('#,###'), remaining) : '',
        ),
        noteController: TextEditingController(),
      ));
    });
    _notifyParent();
  }

  void _removeSplitLine(int index) {
    if (_items.length <= 2) return;
    HapticFeedback.selectionClick();
    setState(() {
      final removed = _items.removeAt(index);
      removed.amountController.dispose();
      removed.noteController.dispose();
    });
    _notifyParent();
  }

  void _applySupermarketPreset() {
    HapticFeedback.mediumImpact();
    if (widget.totalAmount <= 0) return;

    // Supermarket distribution:
    // 1. Groceries / Food: 60%
    // 2. Toiletries / Health & Household: 25%
    // 3. Snacks & Confectionery: 15%
    final groceriesAmount = (widget.totalAmount * 0.60).roundToDouble();
    final toiletriesAmount = (widget.totalAmount * 0.25).roundToDouble();
    final snacksAmount = widget.totalAmount - (groceriesAmount + toiletriesAmount);

    for (final item in _items) {
      item.amountController.dispose();
      item.noteController.dispose();
    }

    setState(() {
      _items = [
        _SplitDraftItem(
          id: const Uuid().v4(),
          categoryId: 'food',
          subcategoryId: 'food_groceries',
          amountController: TextEditingController(text: PeepMask.fmt(NumberFormat('#,###'), groceriesAmount)),
          noteController: TextEditingController(text: 'Groceries (Produce, Meat, Staples)'),
        ),
        _SplitDraftItem(
          id: const Uuid().v4(),
          categoryId: 'health',
          subcategoryId: 'hlth_meds',
          amountController: TextEditingController(text: PeepMask.fmt(NumberFormat('#,###'), toiletriesAmount)),
          noteController: TextEditingController(text: 'Toiletries & Cleaning Essentials'),
        ),
        _SplitDraftItem(
          id: const Uuid().v4(),
          categoryId: 'shopping',
          subcategoryId: null,
          amountController: TextEditingController(text: PeepMask.fmt(NumberFormat('#,###'), snacksAmount)),
          noteController: TextEditingController(text: 'Snacks, Drinks & Treats'),
        ),
      ];
    });
    _notifyParent();
  }

  void _distributeEvenly() {
    if (_items.isEmpty || widget.totalAmount <= 0) return;
    HapticFeedback.lightImpact();

    final count = _items.length;
    final eachBase = (widget.totalAmount / count).floorToDouble();
    final remainder = widget.totalAmount - (eachBase * count);

    for (int i = 0; i < count; i++) {
      final alloc = (i == count - 1) ? (eachBase + remainder) : eachBase;
      _items[i].amountController.text = PeepMask.fmt(NumberFormat('#,###'), alloc);
    }
    setState(() {});
    _notifyParent();
  }

  void _allocateRemainderToItem(int index) {
    if (index >= _items.length) return;
    HapticFeedback.lightImpact();

    final currentItemAmount = _parseAmount(_items[index].amountController.text);
    final newAmount = currentItemAmount + _difference;
    if (newAmount >= 0) {
      _items[index].amountController.text = PeepMask.fmt(NumberFormat('#,###'), newAmount);
      setState(() {});
      _notifyParent();
    }
  }

  void _showCategoryPickerSheet(int itemIndex) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final categories = widget.availableCategories.where((c) => c.id != 'split').toList();
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.55,
          minChildSize: 0.35,
          maxChildSize: 0.85,
          builder: (sheetCtx, scrollController) {
            return Column(
              children: [
                Container(
                  width: 44,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.category_rounded, size: 20, color: Colors.deepPurpleAccent),
                      const SizedBox(width: 8),
                      Text(
                        'Select Split Category',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: categories.length,
                    itemBuilder: (listCtx, idx) {
                      final cat = categories[idx];
                      final isSelected = _items[itemIndex].categoryId == cat.id;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: cat.color.withValues(alpha: 0.2),
                          child: CategoryIcon(category: cat, size: 20),
                        ),
                        title: Text(
                          l10n != null ? cat.getName(l10n) : cat.id,
                          style: TextStyle(
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          ),
                        ),
                        trailing: isSelected
                            ? const Icon(Icons.check_circle_rounded, color: Colors.green)
                            : null,
                        onTap: () {
                          Navigator.pop(ctx);
                          setState(() {
                            _items[itemIndex].categoryId = cat.id;
                            _items[itemIndex].subcategoryId = null;
                          });
                          _notifyParent();
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);
    final allocated = _allocatedTotal;
    final diff = _difference;
    final isBalanced = diff.abs() < 1.0;
    final isOver = diff < -0.99;
    final isUnder = diff > 0.99;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1F28) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isBalanced
              ? Colors.green.withValues(alpha: 0.5)
              : isOver
                  ? Colors.redAccent.withValues(alpha: 0.5)
                  : Colors.amber.withValues(alpha: 0.5),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: (isBalanced ? Colors.green : (isOver ? Colors.red : Colors.amber))
                .withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Header Title & Supermarket Quick-Preset
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.deepPurple.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.call_split_rounded, color: Colors.deepPurpleAccent, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Category Split Breakdown',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      Text(
                        '${_items.length} categories allocated',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                      ),
                    ],
                  ),
                ],
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.auto_awesome_rounded, color: Colors.deepPurpleAccent, size: 20),
                tooltip: 'Quick Presets & Actions',
                onSelected: (val) {
                  if (val == 'supermarket') _applySupermarketPreset();
                  if (val == 'even') _distributeEvenly();
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(
                    value: 'supermarket',
                    child: Row(
                      children: [
                        Icon(Icons.shopping_cart_outlined, color: Colors.orange, size: 18),
                        SizedBox(width: 10),
                        Text('Supermarket Preset (60/25/15)'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'even',
                    child: Row(
                      children: [
                        Icon(Icons.balance_rounded, color: Colors.blue, size: 18),
                        SizedBox(width: 10),
                        Text('Split Evenly (50/50)'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 14),

          // 2. Proportional Multi-Segment Progress Bar
          _buildSegmentedProgressBar(),

          const SizedBox(height: 14),

          // 3. Balance Telemetry Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isBalanced
                  ? (isDark ? Colors.green.shade900.withValues(alpha: 0.3) : Colors.green.shade50)
                  : isOver
                      ? (isDark ? Colors.red.shade900.withValues(alpha: 0.3) : Colors.red.shade50)
                      : (isDark ? Colors.amber.shade900.withValues(alpha: 0.3) : Colors.amber.shade50),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isBalanced
                    ? Colors.green.withValues(alpha: 0.3)
                    : isOver
                        ? Colors.red.withValues(alpha: 0.3)
                        : Colors.amber.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isBalanced
                      ? Icons.check_circle_rounded
                      : isOver
                          ? Icons.error_outline_rounded
                          : Icons.hourglass_top_rounded,
                  size: 20,
                  color: isBalanced
                      ? Colors.green
                      : isOver
                          ? Colors.redAccent
                          : Colors.amber.shade700,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isBalanced
                            ? '✓ Perfectly Balanced (100% Allocated)'
                            : isOver
                                ? 'Over-allocated by ${widget.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), diff.abs())}'
                                : 'Remaining: ${widget.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), diff)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: isBalanced
                              ? Colors.green
                              : isOver
                                  ? Colors.redAccent
                                  : (isDark ? Colors.amber.shade200 : Colors.amber.shade900),
                        ),
                      ),
                      Text(
                        'Total: ${widget.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), widget.totalAmount)} • Allocated: ${widget.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), allocated)}',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                if (isUnder && _items.isNotEmpty)
                  InkWell(
                    onTap: () => _allocateRemainderToItem(_items.length - 1),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade700,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        '+ Auto-Fill',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 4. Split Line Items
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _items.length,
            separatorBuilder: (ctx, idx) => const SizedBox(height: 12),
            itemBuilder: (ctx, index) {
              return _buildSplitItemCard(index, isDark, l10n);
            },
          ),

          const SizedBox(height: 14),

          // 5. Add Split Button & Quick Preset Actions
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _addSplitLine,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add Category Split'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: 'Distribute target amount evenly',
                child: IconButton.outlined(
                  onPressed: _distributeEvenly,
                  icon: const Icon(Icons.balance_rounded, size: 18),
                  style: IconButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.all(12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentedProgressBar() {
    if (widget.totalAmount <= 0) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Container(height: 8, color: Colors.grey.withValues(alpha: 0.2)),
      );
    }

    final total = widget.totalAmount;
    final segments = <Widget>[];

    for (final item in _items) {
      final amount = _parseAmount(item.amountController.text);
      if (amount <= 0) continue;
      final category = CategoryManager.getCategoryById(item.categoryId);
      final flex = (amount / total * 1000).clamp(1, 1000).toInt();

      segments.add(
        Expanded(
          flex: flex,
          child: Tooltip(
            message: '${category.label ?? category.id}: ${widget.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), amount)} (${(amount / total * 100).toStringAsFixed(1)}%)',
            child: Container(
              height: 10,
              decoration: BoxDecoration(
                color: category.color,
                borderRadius: BorderRadius.circular(3),
              ),
              margin: const EdgeInsets.symmetric(horizontal: 1),
            ),
          ),
        ),
      );
    }

    if (_difference > 0.01) {
      final remainingFlex = (_difference / total * 1000).clamp(1, 1000).toInt();
      segments.add(
        Expanded(
          flex: remainingFlex,
          child: Container(
            height: 10,
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(3),
            ),
            margin: const EdgeInsets.symmetric(horizontal: 1),
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: 10,
        color: Colors.grey.withValues(alpha: 0.1),
        child: Row(children: segments.isEmpty ? [Expanded(child: Container(color: Colors.grey.shade400))] : segments),
      ),
    );
  }

  Widget _buildSplitItemCard(int index, bool isDark, AppLocalizations? l10n) {
    final item = _items[index];
    final category = CategoryManager.getCategoryById(item.categoryId);
    final amount = _parseAmount(item.amountController.text);
    final percentage = widget.totalAmount > 0
        ? ((amount / widget.totalAmount) * 100).toStringAsFixed(1)
        : '0.0';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF262836) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: category.color.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Category Picker Pill & Percentage & Delete
          Row(
            children: [
              // Category Pill Button
              InkWell(
                onTap: () => _showCategoryPickerSheet(index),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: category.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CategoryIcon(category: category, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        l10n != null ? category.getName(l10n) : category.id,
                        style: TextStyle(
                          color: category.color,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.arrow_drop_down, size: 18, color: category.color),
                    ],
                  ),
                ),
              ),

              const Spacer(),

              // Percentage Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$percentage%',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
                  ),
                ),
              ),

              if (_items.length > 2) ...[
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18, color: Colors.redAccent),
                  tooltip: 'Remove split line',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () => _removeSplitLine(index),
                ),
              ],
            ],
          ),

          const SizedBox(height: 10),

          // Row 2: Amount Field & Note Field
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Amount Input
              Expanded(
                flex: 4,
                child: TextField(
                  controller: item.amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: false),
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  decoration: InputDecoration(
                    prefixText: '${widget.currencySymbol} ',
                    labelText: 'Amount',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onChanged: (val) {
                    setState(() {});
                    _notifyParent();
                  },
                ),
              ),

              const SizedBox(width: 8),

              // Note Input
              Expanded(
                flex: 5,
                child: TextField(
                  controller: item.noteController,
                  decoration: InputDecoration(
                    labelText: 'Line Note (Optional)',
                    hintText: 'e.g. Vegetables, toiletries',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onChanged: (_) => _notifyParent(),
                ),
              ),
            ],
          ),

          // Row 3: Optional Subcategory Selector if category has subcategories
          if (category.subcategories.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.subdirectory_arrow_right_rounded, size: 14, color: Colors.grey.shade500),
                const SizedBox(width: 4),
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String?>(
                      value: item.subcategoryId,
                      hint: Text(
                        'Select subcategory (optional)',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                      ),
                      isDense: true,
                      icon: const Icon(Icons.arrow_drop_down, size: 18),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('None (General)', style: TextStyle(fontSize: 12)),
                        ),
                        ...category.subcategories.map((sub) {
                          return DropdownMenuItem<String?>(
                            value: sub.id,
                            child: Text(sub.name, style: const TextStyle(fontSize: 12)),
                          );
                        }),
                      ],
                      onChanged: (subId) {
                        setState(() {
                          item.subcategoryId = subId;
                        });
                        _notifyParent();
                      },
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SplitDraftItem {
  final String id;
  String categoryId;
  String? subcategoryId;
  final TextEditingController amountController;
  final TextEditingController noteController;

  _SplitDraftItem({
    required this.id,
    required this.categoryId,
    this.subcategoryId,
    required this.amountController,
    required this.noteController,
  });
}
