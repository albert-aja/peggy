import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/core/utils/currency_amount_helper.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/transaction_template.dart';
import 'package:peggy/domain/services/transaction_template_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';

/// Modal bottom sheet for viewing, adding, editing, pinning, and deleting fast transaction templates.
class ManageTransactionTemplatesSheet extends StatefulWidget {
  final TransactionTemplateService? service;
  final Function(TransactionTemplate template)? onSelectTemplate;
  final String? currency;

  const ManageTransactionTemplatesSheet({
    super.key,
    this.service,
    this.onSelectTemplate,
    this.currency,
  });

  static Future<void> show(
    BuildContext context, {
    TransactionTemplateService? service,
    Function(TransactionTemplate template)? onSelectTemplate,
    String? currency,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ManageTransactionTemplatesSheet(
        service: service,
        onSelectTemplate: onSelectTemplate,
        currency: currency,
      ),
    );
  }

  @override
  State<ManageTransactionTemplatesSheet> createState() =>
      _ManageTransactionTemplatesSheetState();
}

class _ManageTransactionTemplatesSheetState
    extends State<ManageTransactionTemplatesSheet> {
  late final TransactionTemplateService _templateService;

  @override
  void initState() {
    super.initState();
    _templateService = widget.service ?? TransactionTemplateService();
    if (!_templateService.isInitialized) {
      _templateService.initialize();
    }
  }

  String _formatAmount(double amount, String currency) {
    final isZeroDec = CurrencyAmountHelper.isZeroDecimal(currency);
    final formatter = NumberFormat(
      isZeroDec ? '#,###' : '#,##0.00',
      'id_ID',
    );
    final sym = CurrencyAmountHelper.getSymbol(currency);
    return '$sym ${formatter.format(amount)}';
  }

  String _resolveIconEmoji(String? icon, String category) {
    if (icon != null && icon.isNotEmpty) {
      if (icon == 'coffee') return '☕';
      if (icon == 'train') return '🚇';
      if (icon == 'sports') return '⚽';
      if (icon == 'restaurant') return '🍱';
      if (icon == 'local_gas_station') return '⛽';
      if (icon == 'shopping_cart') return '🛒';
      if (icon == 'movie') return '🎬';
      if (icon == 'receipt') return '💡';
      if (icon.length <= 4) return icon; // emoji directly
    }
    switch (category.toLowerCase()) {
      case 'food':
        return '🍔';
      case 'transport':
        return '🚗';
      case 'entertainment':
        return '🎮';
      case 'shopping':
        return '🛍️';
      case 'utilities':
        return '⚡';
      case 'health':
        return '💊';
      case 'salary':
      case 'income':
        return '💰';
      default:
        return '⚡';
    }
  }

  void _openTemplateEditor([TransactionTemplate? existing]) {
    HapticFeedback.lightImpact();
    showDialog(
      context: context,
      builder: (ctx) => _TemplateFormDialog(
        template: existing,
        service: _templateService,
      ),
    );
  }

  void _confirmDelete(TransactionTemplate template) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Preset'),
        content: Text('Are you sure you want to delete "${template.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.expenseRed),
            onPressed: () async {
              Navigator.pop(ctx);
              await _templateService.deleteTemplate(template.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Deleted "${template.title}"'),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _confirmResetDefaults() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset to Defaults?'),
        content: const Text(
          'This will remove custom presets and restore default everyday Indonesian presets (Kopi Kenangan, MRT Commute, Weekly Futsal, etc.).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _templateService.resetToDefaults();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Reset presets to default list'),
                    duration: Duration(seconds: 2),
                  ),
                );
              }
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currency = widget.currency ??
        () {
          try {
            return Provider.of<ThemeProvider>(context, listen: false).currency;
          } catch (_) {
            return 'IDR';
          }
        }();

    return AnimatedBuilder(
      animation: _templateService,
      builder: (context, _) {
        final templates = _templateService.activeTemplates;

        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.45,
          maxChildSize: 0.95,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 18,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Drag handle
                  Center(
                    child: Container(
                      margin: const EdgeInsets.only(top: 10, bottom: 8),
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.grey[700] : Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),

                  // Header bar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.bolt_rounded,
                            color: Colors.amber,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Fast Presets Manager',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '${templates.length} saved 1-tap templates',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Add new preset',
                          icon: const Icon(Icons.add_circle, color: Color(0xFF059669), size: 28),
                          onPressed: () => _openTemplateEditor(),
                        ),
                        PopupMenuButton<String>(
                          icon: const Icon(Icons.more_vert),
                          onSelected: (val) {
                            if (val == 'reset') _confirmResetDefaults();
                            if (val == 'add') _openTemplateEditor();
                          },
                          itemBuilder: (ctx) => [
                            const PopupMenuItem(
                              value: 'add',
                              child: Row(
                                children: [
                                  Icon(Icons.add, size: 18),
                                  SizedBox(width: 8),
                                  Text('Create New Preset'),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'reset',
                              child: Row(
                                children: [
                                  Icon(Icons.refresh, size: 18),
                                  SizedBox(width: 8),
                                  Text('Reset to Defaults'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const Divider(height: 1),

                  // Template list
                  Expanded(
                    child: templates.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.bolt_outlined,
                                    size: 54,
                                    color: isDark ? Colors.grey[600] : Colors.grey[400],
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'No Fast Presets Yet',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Save your frequently repeated expenses like daily coffee or commute for 1-tap fast logging.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  ElevatedButton.icon(
                                    icon: const Icon(Icons.refresh),
                                    label: const Text('Load Defaults'),
                                    onPressed: _confirmResetDefaults,
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            controller: scrollController,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            itemCount: templates.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final template = templates[index];
                              final emoji = _resolveIconEmoji(
                                template.icon,
                                template.category,
                              );
                              final formattedNominal =
                                  _formatAmount(template.amount, currency);

                              return Material(
                                color: isDark
                                    ? const Color(0xFF0F172A)
                                    : Colors.grey.shade50,
                                borderRadius: BorderRadius.circular(16),
                                elevation: 0.5,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () {
                                    if (widget.onSelectTemplate != null) {
                                      Navigator.pop(context);
                                      widget.onSelectTemplate!(template);
                                    } else {
                                      _openTemplateEditor(template);
                                    }
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    child: Row(
                                      children: [
                                        // Emoji / icon container
                                        Container(
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                            color: Color(
                                              template.colorValue ??
                                                  (isDark
                                                      ? 0xFF334155
                                                      : 0xFFE2E8F0),
                                            ).withValues(alpha: 0.22),
                                            shape: BoxShape.circle,
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            emoji,
                                            style: const TextStyle(fontSize: 22),
                                          ),
                                        ),
                                        const SizedBox(width: 12),

                                        // Title, Category, Amount
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      template.title,
                                                      style: const TextStyle(
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: 15,
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  if (template.isPinned)
                                                    const Padding(
                                                      padding: EdgeInsets.only(left: 4),
                                                      child: Icon(
                                                        Icons.push_pin,
                                                        size: 14,
                                                        color: Colors.amber,
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              const SizedBox(height: 3),
                                              Row(
                                                children: [
                                                  Text(
                                                    formattedNominal,
                                                    style: TextStyle(
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 13,
                                                      color: template.isIncome
                                                          ? AppColors.incomeGreen
                                                          : (isDark
                                                              ? Colors.amber.shade300
                                                              : Colors.amber.shade900),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: isDark
                                                          ? Colors.grey[800]
                                                          : Colors.grey[200],
                                                      borderRadius:
                                                          BorderRadius.circular(6),
                                                    ),
                                                    child: Text(
                                                      template.category.toUpperCase(),
                                                      style: TextStyle(
                                                        fontSize: 9,
                                                        fontWeight: FontWeight.w600,
                                                        color: isDark
                                                            ? Colors.grey[300]
                                                            : Colors.grey[700],
                                                      ),
                                                    ),
                                                  ),
                                                  if (template.useCount > 0) ...[
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      '• ${template.useCount}x used',
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        color: isDark
                                                            ? Colors.grey[400]
                                                            : Colors.grey[600],
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),

                                        // Actions: Pin and Edit/Delete
                                        IconButton(
                                          icon: Icon(
                                            template.isPinned
                                                ? Icons.push_pin
                                                : Icons.push_pin_outlined,
                                            size: 20,
                                            color: template.isPinned
                                                ? Colors.amber
                                                : Colors.grey,
                                          ),
                                          tooltip: template.isPinned
                                              ? 'Unpin preset'
                                              : 'Pin to front',
                                          onPressed: () {
                                            HapticFeedback.selectionClick();
                                            _templateService.togglePin(template.id);
                                          },
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.edit_outlined,
                                            size: 20,
                                          ),
                                          onPressed: () =>
                                              _openTemplateEditor(template),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            size: 20,
                                            color: Colors.redAccent,
                                          ),
                                          onPressed: () =>
                                              _confirmDelete(template),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),

                  // Bottom action bar
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.add),
                          label: const Text('Create New Preset'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF059669),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () => _openTemplateEditor(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

/// Dialog for creating or updating a TransactionTemplate
class _TemplateFormDialog extends StatefulWidget {
  final TransactionTemplate? template;
  final TransactionTemplateService service;

  const _TemplateFormDialog({
    this.template,
    required this.service,
  });

  @override
  State<_TemplateFormDialog> createState() => _TemplateFormDialogState();
}

class _TemplateFormDialogState extends State<_TemplateFormDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _tagsController;
  late TransactionType _type;
  late String _category;
  late String _icon;
  late bool _isPinned;

  final List<String> _popularIcons = [
    '☕',
    '🚇',
    '⚽',
    '🍱',
    '⛽',
    '🛒',
    '🎬',
    '💡',
    '💊',
    '🍔',
    '🚗',
    '✈️',
    '📱',
    '🏋️',
    '🧺',
    '💰',
  ];

  final List<String> _commonCategories = [
    'food',
    'transport',
    'entertainment',
    'shopping',
    'utilities',
    'health',
    'education',
    'housing',
    'salary',
    'other',
  ];

  @override
  void initState() {
    super.initState();
    final t = widget.template;
    _titleController = TextEditingController(text: t?.title ?? '');
    _amountController = TextEditingController(
      text: t != null ? t.amount.toStringAsFixed(0) : '',
    );
    _descriptionController =
        TextEditingController(text: t?.description ?? '');
    _tagsController = TextEditingController(text: t?.tags.join(', ') ?? '');
    _type = t?.type ?? TransactionType.expense;
    _category = t?.category ?? 'food';
    _icon = t?.icon ?? '☕';
    _isPinned = t?.isPinned ?? false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _descriptionController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    final amount = double.tryParse(
          _amountController.text.trim().replaceAll(',', ''),
        ) ??
        0.0;

    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a preset title')),
      );
      return;
    }
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid positive amount')),
      );
      return;
    }

    final tags = _tagsController.text
        .split(',')
        .map((s) => s.trim().replaceAll('#', ''))
        .where((s) => s.isNotEmpty)
        .toList();

    if (widget.template != null) {
      final updated = widget.template!.copyWith(
        title: title,
        amount: amount,
        type: _type,
        category: _category,
        icon: _icon,
        description: _descriptionController.text.trim(),
        tags: tags,
        isPinned: _isPinned,
      );
      await widget.service.updateTemplate(updated);
    } else {
      final newTemplate = TransactionTemplate(
        id: '',
        title: title,
        amount: amount,
        type: _type,
        category: _category,
        icon: _icon,
        description: _descriptionController.text.trim(),
        tags: tags,
        isPinned: _isPinned,
      );
      await widget.service.createTemplate(newTemplate);
    }

    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AlertDialog(
      title: Text(widget.template != null ? 'Edit Preset' : 'New Fast Preset'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Preset Title *',
                hintText: 'e.g. Daily Kopi Kenangan',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.title),
              ),
            ),
            const SizedBox(height: 12),

            // Amount
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Nominal Amount *',
                hintText: 'e.g. 22000',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.payments_outlined),
              ),
            ),
            const SizedBox(height: 12),

            // Type selector
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Expense')),
                    selected: _type == TransactionType.expense,
                    selectedColor: Colors.redAccent.withValues(alpha: 0.2),
                    onSelected: (val) {
                      if (val) setState(() => _type = TransactionType.expense);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Income')),
                    selected: _type == TransactionType.income,
                    selectedColor: Colors.green.withValues(alpha: 0.2),
                    onSelected: (val) {
                      if (val) setState(() => _type = TransactionType.income);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Category picker
            DropdownButtonFormField<String>(
              value: _commonCategories.contains(_category) ? _category : 'other',
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.category_outlined),
              ),
              items: _commonCategories.map((c) {
                return DropdownMenuItem(
                  value: c,
                  child: Text(c.toUpperCase()),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _category = val);
              },
            ),
            const SizedBox(height: 12),

            // Icon/Emoji selector
            const Text(
              'Preset Icon',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _popularIcons.map((emoji) {
                final isSelected = _icon == emoji;
                return InkWell(
                  onTap: () => setState(() => _icon = emoji),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.amber.withValues(alpha: 0.3)
                          : (isDark ? Colors.grey[800] : Colors.grey[200]),
                      borderRadius: BorderRadius.circular(8),
                      border: isSelected
                          ? Border.all(color: Colors.amber, width: 2)
                          : null,
                    ),
                    child: Text(emoji, style: const TextStyle(fontSize: 20)),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),

            // Tags
            TextField(
              controller: _tagsController,
              decoration: const InputDecoration(
                labelText: 'Tags (comma-separated)',
                hintText: 'coffee, daily, work',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.tag),
              ),
            ),
            const SizedBox(height: 12),

            // Description / Note
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Notes / Description (Optional)',
                hintText: 'e.g. Kopi Kenangan Mantan Regular',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.notes),
              ),
            ),
            const SizedBox(height: 12),

            // Pin toggle
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Pin to front of list'),
              subtitle: const Text('Always show at the top of presets'),
              value: _isPinned,
              onChanged: (val) => setState(() => _isPinned = val),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _save,
          child: const Text('Save Preset'),
        ),
      ],
    );
  }
}
