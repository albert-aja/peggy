import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:intl/intl.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/data/models/recurring_transaction.dart';
import 'package:peggy/data/models/category.dart';
// import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/scheduler_service.dart';
import 'package:peggy/domain/services/category_service.dart';
import 'package:peggy/presentation/widgets/snooze_digest_modal_sheet.dart';
import 'package:peggy/domain/services/local_pattern_analyzer.dart';
import 'package:peggy/presentation/screens/local_personalization_screen.dart';
import 'package:peggy/domain/services/supabase_auth_service.dart';

class RecurringScreen extends StatefulWidget {
  final RecurringCandidate? suggestedDraft;
  const RecurringScreen({super.key, this.suggestedDraft});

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
    if (widget.suggestedDraft != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showAddDialog(suggestion: widget.suggestedDraft);
      });
    }
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      await _scheduler.loadRules();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showAddDialog({RecurringCandidate? suggestion}) {
    final draftScope = SupabaseAuthService().currentUserId;
    final l10n = AppLocalizations.of(context)!;
    final titleController = TextEditingController(text: suggestion?.source.title);
    final amountController = TextEditingController(
        text: suggestion?.source.amount.toString());
    final descriptionController = TextEditingController();
    String selectedType = suggestion?.source.type.name ?? 'expense';
    String selectedCategory = suggestion?.source.category ?? 'food';
    RecurringFrequency selectedFrequency =
        suggestion?.frequency ?? RecurringFrequency.monthly;
    List<Category> categories = CategoryManager.getCategoriesByType(selectedType)
        .where((category) => category.id != 'split').toList();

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
              if (ctx.mounted && list.isNotEmpty) {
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
                  if (suggestion != null)
                    Text('Review local pattern: ${suggestion.currency}. '
                        'Next date: ${DateFormat.yMMMd().format(suggestion.nextDate)}. '
                        'Saving creates a paused schedule; review funding and '
                        'activate deliberately later. No transaction executes here.'),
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
                    initialValue: selectedType,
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
                      setDialogState(() {
                        selectedType = v!;
                        categories = CategoryManager.getCategoriesByType(selectedType)
                            .where((category) => category.id != 'split').toList();
                        selectedCategory = categories.isEmpty ? '' : categories.first.id;
                      });
                      _categoryService
                          .fetchCategories(v == 'expense' ? 0 : 1,
                              Localizations.localeOf(context).languageCode)
                          .then((list) {
                        if (ctx.mounted && list.isNotEmpty) {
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
                    initialValue: categories.any((c) => c.id == selectedCategory)
                        ? selectedCategory : null,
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
                    initialValue: selectedFrequency,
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
                  if (draftScope != SupabaseAuthService().currentUserId) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Account changed. Reopen this schedule '
                            'from the current account.')));
                    return;
                  }
                  final title = titleController.text.trim();
                  final amount =
                      double.tryParse(amountController.text.trim());
                  if (title.isEmpty || amount == null || !amount.isFinite ||
                      amount <= 0 ||
                      !categories.any((c) => c.id == selectedCategory)) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Enter a title, positive finite amount, '
                            'and available category before saving.')));
                    return;
                  }
                  Navigator.pop(ctx);
                  try {
                    await _scheduler.addRule(
                      title: title,
                      amount: amount,
                      type: selectedType,
                      category: selectedCategory,
                      frequency: selectedFrequency,
                      nextExecutionDate: suggestion?.nextDate,
                      pocketId: suggestion?.source.pocketId,
                      currency: suggestion?.currency,
                      isActive: suggestion == null,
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

  Future<void> _snoozeRule(RecurringTransaction rule) async {
    final now = DateTime.now();
    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.snooze, color: Colors.amber, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Snooze "${rule.title}"',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Currently due: ${DateFormat('MMM dd, yyyy').format(rule.effectiveNextExecutionDate)}',
                            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.calendar_today, size: 20),
                  title: const Text('Snooze 1 Day'),
                  subtitle: Text(
                    'Postpone to ${DateFormat('EEEE, MMM dd').format(now.add(const Duration(days: 1)))}',
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await _applySnooze(rule, now.add(const Duration(days: 1)));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.calendar_view_week, size: 20),
                  title: const Text('Snooze 3 Days'),
                  subtitle: Text(
                    'Postpone to ${DateFormat('EEEE, MMM dd').format(now.add(const Duration(days: 3)))}',
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await _applySnooze(rule, now.add(const Duration(days: 3)));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.date_range, size: 20),
                  title: const Text('Snooze 1 Week'),
                  subtitle: Text(
                    'Postpone to ${DateFormat('EEEE, MMM dd').format(now.add(const Duration(days: 7)))}',
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await _applySnooze(rule, now.add(const Duration(days: 7)));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.edit_calendar, size: 20),
                  title: const Text('Pick Custom Date...'),
                  subtitle: const Text('Choose a specific postponement date'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: rule.effectiveNextExecutionDate.isAfter(now)
                          ? rule.effectiveNextExecutionDate.add(const Duration(days: 1))
                          : now.add(const Duration(days: 1)),
                      firstDate: now.add(const Duration(days: 1)),
                      lastDate: now.add(const Duration(days: 365)),
                    );
                    if (picked != null) {
                      await _applySnooze(rule, picked);
                    }
                  },
                ),
                if (rule.isSnoozed) ...[
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.restore, color: Colors.blueGrey, size: 20),
                    title: const Text('Restore Original Cadence'),
                    subtitle: Text(
                      'Revert due date to ${DateFormat('MMM dd, yyyy').format(rule.nextExecutionDate)}',
                    ),
                    onTap: () async {
                      Navigator.pop(ctx);
                      await _scheduler.unsnoozeRule(rule.id);
                      if (mounted) {
                        setState(() {});
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Restored "${rule.title}" to standard cadence (${DateFormat('MMM dd').format(rule.nextExecutionDate)})',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _applySnooze(RecurringTransaction rule, DateTime targetDate) async {
    final updated = await _scheduler.snoozeRule(rule.id, targetDate);
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Snoozed "${rule.title}" until ${DateFormat('MMM dd, yyyy').format(updated.effectiveNextExecutionDate)}',
          ),
          backgroundColor: Colors.amber[800],
        ),
      );
    }
  }

  Future<void> _skipOccurrence(RecurringTransaction rule) async {
    final nextCandidate = rule.computeNextDate(fromDate: rule.nextExecutionDate);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.skip_next, color: Colors.blueAccent),
            const SizedBox(width: 8),
            const Text('Skip Occurrence?'),
          ],
        ),
        content: Text(
          'Skip the upcoming occurrence of "${rule.title}" due on ${DateFormat('MMM dd, yyyy').format(rule.effectiveNextExecutionDate)}?\n\n'
          '• Next occurrence will be scheduled for ${DateFormat('MMM dd, yyyy').format(nextCandidate)}.\n'
          '• No expense or income transaction will be created.\n'
          '• The overarching recurring rule remains active and untouched.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blueAccent,
              foregroundColor: Colors.white,
            ),
            child: const Text('Skip Occurrence'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final updated = await _scheduler.skipRuleOccurrence(rule.id);
      setState(() {});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Skipped occurrence. Next occurrence due ${DateFormat('MMM dd, yyyy').format(updated.nextExecutionDate)}.',
            ),
            backgroundColor: Colors.blueAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final rules = _scheduler.rules;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: Colors.white,
        title: Text(l10n.recurringTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Review local recurring patterns',
            icon: const Icon(Icons.memory, color: Colors.white),
            onPressed: () => Navigator.push(context, MaterialPageRoute<void>(
                builder: (_) => const LocalPersonalizationScreen())),
          ),
          IconButton(
            tooltip: 'Smart Snooze Digest',
            icon: const Icon(Icons.wb_sunny_outlined, color: Colors.amber),
            onPressed: () => SnoozeDigestModalSheet.show(
              context,
              onActionsCompleted: _load,
            ),
          ),
          IconButton(
            tooltip: 'Process Due Now',
            icon: const Icon(Icons.play_circle_outline, color: Colors.white),
            onPressed: _processDueNow,
          ),
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _load,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: const Icon(Icons.add),
        label: Text(l10n.addRecurring, style: const TextStyle(fontWeight: FontWeight.w600)),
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
                      itemCount: rules.length + 1,
                      itemBuilder: (ctx, i) {
                        if (i == 0) {
                          final now = DateTime.now();
                          final expiringRules = rules.where((r) =>
                              r.isActive &&
                              r.isSnoozed &&
                              r.snoozedUntil != null &&
                              !r.snoozedUntil!.isAfter(now.add(const Duration(hours: 24)))).toList();
                          if (expiringRules.isEmpty) return const SizedBox.shrink();
                          return InkWell(
                            onTap: () => SnoozeDigestModalSheet.show(
                              context,
                              onActionsCompleted: _load,
                            ),
                            child: Container(
                              margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
                                ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFFDE68A)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.wb_sunny_rounded, color: Color(0xFFD97706), size: 20),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      '${expiringRules.length} snoozed bill${expiringRules.length > 1 ? 's' : ''} waking up — Review 1-tap actions',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF92400E),
                                      ),
                                    ),
                                  ),
                                  const Icon(Icons.arrow_forward_ios, color: Color(0xFFD97706), size: 12),
                                ],
                              ),
                            ),
                          );
                        }
                        final rule = rules[i - 1];
                        return _RecurringCard(
                          rule: rule,
                          l10n: l10n,
                          onToggleActive: () => _toggleActive(rule),
                          onDelete: () => _deleteRule(rule),
                          onSnooze: () => _snoozeRule(rule),
                          onSkipOccurrence: () => _skipOccurrence(rule),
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
  final VoidCallback onSnooze;
  final VoidCallback onSkipOccurrence;

  const _RecurringCard({
    required this.rule,
    required this.l10n,
    required this.onToggleActive,
    required this.onDelete,
    required this.onSnooze,
    required this.onSkipOccurrence,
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
    final isDue = rule.isActive && !rule.effectiveNextExecutionDate.isAfter(DateTime.now());
    final isSnoozed = rule.isSnoozed;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: rule.isActive ? 1 : 0,
      color: rule.isActive ? null : Colors.grey[100],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isDue
              ? Colors.orange
              : (isSnoozed ? Colors.amber : Colors.transparent),
          width: (isDue || isSnoozed) ? 1.5 : 0,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor:
                      (isIncome ? Colors.green : Colors.red).withValues(alpha: rule.isActive ? 0.15 : 0.05),
                  child: Icon(
                    isSnoozed ? Icons.snooze : Icons.repeat,
                    color: isSnoozed
                        ? Colors.amber[800]
                        : (isIncome ? Colors.green : Colors.red)
                            .withValues(alpha: rule.isActive ? 1.0 : 0.4),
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
                          if (isSnoozed) ...[
                            const SizedBox(width: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.amber.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.snooze, size: 10, color: Colors.amber),
                                  const SizedBox(width: 2),
                                  Text(
                                    'SNOOZED to ${DateFormat('MMM dd').format(rule.snoozedUntil!)}',
                                    style: TextStyle(
                                      color: Colors.amber[900],
                                      fontWeight: FontWeight.bold,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_frequencyLabel()} • ${rule.category}',
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isSnoozed
                            ? 'Snoozed Run: ${DateFormat('MMM dd, yyyy').format(rule.effectiveNextExecutionDate)} (Cadence: ${DateFormat('MMM dd').format(rule.nextExecutionDate)})'
                            : '${l10n.nextExecution} ${DateFormat('MMM dd, yyyy').format(rule.nextExecutionDate)}',
                        style: TextStyle(
                          color: isSnoozed ? Colors.amber[900] : Colors.grey[500],
                          fontSize: 11,
                          fontWeight: isSnoozed ? FontWeight.w500 : FontWeight.normal,
                        ),
                      ),
                      if (rule.lastSkippedDate != null)
                        Text(
                          'Last skipped: ${DateFormat('MMM dd, yyyy').format(rule.lastSkippedDate!)}',
                          style: TextStyle(color: Colors.grey[400], fontSize: 10, fontStyle: FontStyle.italic),
                        ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${isIncome ? '+' : '-'} ${rule.currency == null ? '' : '${rule.currency} '}${rule.amount.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: (isIncome ? Colors.green : Colors.red)
                            .withValues(alpha: rule.isActive ? 1.0 : 0.5),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Snooze Button
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: isSnoozed ? Colors.amber[900] : Colors.indigo,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  icon: Icon(isSnoozed ? Icons.edit_calendar : Icons.snooze, size: 16),
                  label: Text(
                    isSnoozed ? 'Edit Snooze' : 'Snooze',
                    style: const TextStyle(fontSize: 12),
                  ),
                  onPressed: onSnooze,
                ),
                // Skip Button
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: Colors.blueAccent,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  icon: const Icon(Icons.skip_next, size: 16),
                  label: const Text('Skip Next', style: TextStyle(fontSize: 12)),
                  onPressed: onSkipOccurrence,
                ),
                // Pause / Activate Button
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    rule.isActive ? Icons.pause_circle_outline : Icons.play_circle_outline,
                    size: 20,
                    color: rule.isActive ? Colors.blueGrey : Colors.green,
                  ),
                  tooltip: rule.isActive ? 'Pause' : 'Activate',
                  onPressed: onToggleActive,
                ),
                // Delete Button
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
                  tooltip: 'Delete',
                  onPressed: onDelete,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}