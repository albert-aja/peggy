import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/data/models/recurring_transaction.dart';
import 'package:peggy/data/models/category.dart';
// import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/scheduler_service.dart';
import 'package:peggy/domain/services/category_service.dart';

class RecurringScreen extends StatefulWidget {
  const RecurringScreen({super.key});

  @override
  State<RecurringScreen> createState() => _RecurringScreenState();
}

class _RecurringScreenState extends State<RecurringScreen> {
  final SchedulerService _scheduler = SchedulerService();
  final CategoryService _categoryService = CategoryService();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      await _scheduler.loadRules();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showAddDialog() {
    final l10n = AppLocalizations.of(context)!;
    final titleController = TextEditingController();
    final amountController = TextEditingController();
    final descriptionController = TextEditingController();
    String selectedType = 'expense';
    String selectedCategory = 'food';
    RecurringFrequency selectedFrequency = RecurringFrequency.monthly;
    List<Category> categories = CategoryManager.getCategories();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          // Load categories if not yet loaded
          if (categories.isEmpty) {
            _categoryService
                .fetchCategories(selectedType == 'expense' ? 0 : 1,
                    Localizations.localeOf(context).languageCode)
                .then((list) {
              if (list.isNotEmpty) {
                setDialogState(() {
                  categories = list;
                  selectedCategory = list.first.id;
                });
              }
            }).catchError((_) {});
          }

          return AlertDialog(
            title: Text(l10n.addRecurring),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: 'Title',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: l10n.amount,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: selectedType,
                    decoration: InputDecoration(
                      labelText: l10n.type,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    items: [
                      DropdownMenuItem(
                          value: 'income', child: Text(l10n.incomeType)),
                      DropdownMenuItem(
                          value: 'expense', child: Text(l10n.expenseType)),
                    ],
                    onChanged: (v) {
                      setDialogState(() => selectedType = v!);
                      _categoryService
                          .fetchCategories(v == 'expense' ? 0 : 1,
                              Localizations.localeOf(context).languageCode)
                          .then((list) {
                        if (list.isNotEmpty) {
                          setDialogState(() {
                            categories = list;
                            selectedCategory = list.first.id;
                          });
                        }
                      }).catchError((_) {});
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: selectedCategory,
                    decoration: InputDecoration(
                      labelText: l10n.category,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    items: categories.isNotEmpty
                        ? categories
                            .map((c) => DropdownMenuItem(
                                  value: c.id,
                                  child: Row(children: [
                                    Icon(c.icon, size: 16, color: c.color),
                                    const SizedBox(width: 8),
                                    Text(c.id),
                                  ]),
                                ))
                            .toList()
                        : [
                            DropdownMenuItem(
                                value: 'other', child: const Text('Other'))
                          ],
                    onChanged: (v) =>
                        setDialogState(() => selectedCategory = v!),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<RecurringFrequency>(
                    value: selectedFrequency,
                    decoration: InputDecoration(
                      labelText: 'Frequency',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    items: [
                      DropdownMenuItem(
                          value: RecurringFrequency.daily,
                          child: Text(l10n.frequencyDaily)),
                      DropdownMenuItem(
                          value: RecurringFrequency.weekly,
                          child: Text(l10n.frequencyWeekly)),
                      DropdownMenuItem(
                          value: RecurringFrequency.monthly,
                          child: Text(l10n.frequencyMonthly)),
                    ],
                    onChanged: (v) =>
                        setDialogState(() => selectedFrequency = v!),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descriptionController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: l10n.description,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l10n.cancel),
              ),
              ElevatedButton(
                onPressed: () async {
                  final title = titleController.text.trim();
                  final amount =
                      double.tryParse(amountController.text.trim());
                  if (title.isEmpty || amount == null || amount <= 0) return;
                  Navigator.pop(ctx);
                  try {
                    await _scheduler.addRule(
                      title: title,
                      amount: amount,
                      type: selectedType,
                      category: selectedCategory,
                      frequency: selectedFrequency,
                      description: descriptionController.text.trim().isEmpty
                          ? null
                          : descriptionController.text.trim(),
                    );
                    if (mounted) {
                      setState(() {});
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.recurringAdded)),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error: $e')),
                      );
                    }
                  }
                },
                child: Text(l10n.save),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _deleteRule(RecurringTransaction rule) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.confirmDeleteTitle),
        content: Text(l10n.confirmDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _scheduler.deleteRule(rule.id);
      setState(() {});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.recurringDeleted)),
        );
      }
    }
  }

  @override
  Future<void> _processDueNow() async {
    setState(() => _isLoading = true);
    try {
      final processed = await _scheduler.executeScheduledTransactions(bypassAuth: true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              processed > 0
                  ? 'Processed $processed due recurring transaction(s)'
                  : 'No recurring transactions are due right now',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleActive(RecurringTransaction rule) async {
    await _scheduler.toggleRuleActive(rule.id);
    setState(() {});
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(rule.isActive ? 'Paused "${rule.title}"' : 'Activated "${rule.title}"'),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final rules = _scheduler.rules;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.recurringTitle),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Process Due Now',
            icon: const Icon(Icons.play_circle_outline),
            onPressed: _processDueNow,
          ),
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        icon: const Icon(Icons.add),
        label: Text(l10n.addRecurring),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: rules.isEmpty
                  ? ListView(
                      children: [
                        SizedBox(height: MediaQuery.of(context).size.height * 0.25),
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.repeat, size: 72, color: Colors.grey[300]),
                              const SizedBox(height: 16),
                              Text(
                                l10n.noData,
                                style: TextStyle(color: Colors.grey[500]),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Tap + to set up a recurring transaction',
                                style: TextStyle(color: Colors.grey[400], fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 100, top: 8),
                      itemCount: rules.length,
                      itemBuilder: (ctx, i) {
                        final rule = rules[i];
                        return _RecurringCard(
                          rule: rule,
                          l10n: l10n,
                          onToggleActive: () => _toggleActive(rule),
                          onDelete: () => _deleteRule(rule),
                        );
                      },
                    ),
            ),
    );
  }
}

class _RecurringCard extends StatelessWidget {
  final RecurringTransaction rule;
  final AppLocalizations l10n;
  final VoidCallback onToggleActive;
  final VoidCallback onDelete;

  const _RecurringCard({
    required this.rule,
    required this.l10n,
    required this.onToggleActive,
    required this.onDelete,
  });

  String _frequencyLabel() {
    switch (rule.frequency) {
      case RecurringFrequency.daily:
        return l10n.frequencyDaily;
      case RecurringFrequency.weekly:
        return l10n.frequencyWeekly;
      default:
        return l10n.frequencyMonthly;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = rule.type == 'income';
    final isDue = rule.isActive && !rule.nextExecutionDate.isAfter(DateTime.now());

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: rule.isActive ? 1 : 0,
      color: rule.isActive ? null : Colors.grey[100],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isDue ? Colors.orange : Colors.transparent,
          width: isDue ? 1.5 : 0,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor:
                  (isIncome ? Colors.green : Colors.red).withValues(alpha: rule.isActive ? 0.15 : 0.05),
              child: Icon(
                Icons.repeat,
                color: (isIncome ? Colors.green : Colors.red).withValues(alpha: rule.isActive ? 1.0 : 0.4),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          rule.title,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: rule.isActive ? null : Colors.grey[600],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (isDue)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'DUE',
                            style: TextStyle(
                              color: Colors.orange,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_frequencyLabel()} • ${rule.category}',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${l10n.nextExecution} ${DateFormat('MMM dd, yyyy').format(rule.nextExecutionDate)}',
                    style: TextStyle(color: Colors.grey[500], fontSize: 11),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${isIncome ? '+' : '-'} ${rule.amount.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: (isIncome ? Colors.green : Colors.red).withValues(alpha: rule.isActive ? 1.0 : 0.5),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(
                        rule.isActive ? Icons.pause_circle_outline : Icons.play_circle_outline,
                        size: 20,
                        color: rule.isActive ? Colors.blueGrey : Colors.green,
                      ),
                      tooltip: rule.isActive ? 'Pause' : 'Activate',
                      onPressed: onToggleActive,
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
                      tooltip: 'Delete',
                      onPressed: onDelete,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

