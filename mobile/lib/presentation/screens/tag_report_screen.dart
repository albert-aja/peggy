import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:peggy/data/models/tag_summary.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/core/utils/tag_utils.dart';
import 'package:peggy/core/utils/csv_file_export.dart';
import 'package:peggy/domain/services/tag_budget_service.dart';
import 'package:peggy/data/models/transaction_search_filter.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/advanced_search_screen.dart';

enum _TagReportPeriod { thisMonth, last3Months, allTime }

/// Aggregated spending report grouped by `#tag`.
class TagReportScreen extends StatefulWidget {
  final TransactionService? txService;

  const TagReportScreen({super.key, this.txService});

  @override
  State<TagReportScreen> createState() => _TagReportScreenState();
}

class _TagReportScreenState extends State<TagReportScreen> {
  late final TransactionService _txService;
  _TagReportPeriod _period = _TagReportPeriod.thisMonth;
  bool _isLoading = true;
  String? _error;
  List<Transaction> _transactions = [];
  Map<String, double> _caps = {};

  @override
  void initState() {
    super.initState();
    _txService = widget.txService ?? TransactionService();
    _load();
  }

  Future<void> _load() async {
    try {
      final transactions = await _txService.getStoredTransactions();
      final caps = await TagBudgetService(_txService.tagProfileId).load();
      if (!mounted) return;
      setState(() {
        _transactions = transactions;
        _caps = caps;
        _error = null;
        _isLoading = false;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = 'Could not load tags: $error';
          _isLoading = false;
        });
      }
    }
  }

  List<TagSummary> _summaries() {
    final now = DateTime.now();
    final start = _period == _TagReportPeriod.allTime
        ? null
        : DateTime(
            now.year,
            now.month - (_period == _TagReportPeriod.last3Months ? 2 : 0),
            1,
          );
    final end = DateTime(now.year, now.month + 1, 1);
    final summaries = TagSummary.aggregate(
      _transactions.where(
        (tx) =>
            start == null ||
            (!tx.date.isBefore(start) && tx.date.isBefore(end)),
      ),
    );
    for (final tag in _caps.keys) {
      if (!summaries.any((s) => s.tag == tag)) {
        summaries.add(
          TagSummary(tag: tag, count: 0, totalExpense: 0, totalIncome: 0),
        );
      }
    }
    return summaries;
  }

  List<({DateTime month, double expense})> _trend(String tag) {
    final now = DateTime.now();
    return List.generate(6, (i) {
      final month = DateTime(now.year, now.month - 5 + i);
      final summaries = TagSummary.aggregate(
        _transactions.where(
          (tx) => tx.date.year == month.year && tx.date.month == month.month,
        ),
      );
      final expense = summaries
          .where((s) => s.tag == tag)
          .fold<double>(0, (sum, s) => sum + s.totalExpense);
      return (month: month, expense: expense);
    });
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$error')));
  }

  Future<String?> _prompt(String title, {String initial = ''}) {
    var value = initial;
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextFormField(
          initialValue: initial,
          autofocus: true,
          onChanged: (text) => value = text,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, value.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _manage(String tag, String action) async {
    try {
      if (action == 'budget') {
        final value = await _prompt(
          'Monthly cap for #$tag (blank removes)',
          initial: _caps[tag]?.toString() ?? '',
        );
        if (value == null || !mounted) return;
        final cap = value.isEmpty ? null : double.tryParse(value);
        if (value.isNotEmpty && cap == null) {
          throw ArgumentError('Enter a positive amount.');
        }
        final budgets = TagBudgetService(_txService.tagProfileId);
        await budgets.setCap(tag, cap);
        await budgets.checkAlerts(_transactions);
      } else {
        String? replacement;
        if (action != 'delete') {
          replacement = await _prompt(
            'Rename / merge #$tag into',
            initial: tag,
          );
          if (replacement == null || !mounted) return;
          if (!TagUtils.isValid(replacement)) {
            throw ArgumentError('Invalid hashtag.');
          }
          if (TagUtils.normalize(replacement) == tag) return;
        }
        if (!mounted) return;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(
              action == 'delete' ? 'Delete #$tag?' : 'Rename / merge #$tag?',
            ),
            content: const Text(
              'This changes matching hashtags in all transaction and split notes. Undo is available afterward. Tag budgets are kept separately.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Confirm'),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
        final originals = await _txService.rewriteTag(tag, replacement);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Updated ${originals.length} transactions'),
            duration: const Duration(seconds: 10),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () async {
                try {
                  await _txService.undoTagRewrite(originals);
                  await _load();
                } catch (error) {
                  if (mounted) _showError(error);
                }
              },
            ),
          ),
        );
      }
      await _load();
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _export() async {
    try {
      final csv = CsvFileExport.encode([
        ['Tag', 'Period', 'Count', 'Expense', 'Income', 'Net'],
        for (final s in _summaries())
          [
            '#${s.tag}',
            _label(_period),
            s.count,
            s.totalExpense,
            s.totalIncome,
            s.net,
          ],
      ]);
      await CsvFileExport.save('peggy_tags.csv', csv);
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  String _label(_TagReportPeriod p) {
    switch (p) {
      case _TagReportPeriod.thisMonth:
        return 'This Month';
      case _TagReportPeriod.last3Months:
        return 'Last 3 Months';
      case _TagReportPeriod.allTime:
        return 'All Time';
    }
  }

  void _openTag(TagSummary s) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdvancedSearchScreen(
          initialFilter: TransactionSearchFilter(tags: {s.tag}),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final symbol = Provider.of<ThemeProvider>(context).currencySymbol;
    final fmt = NumberFormat('#,###');
    final summaries = _isLoading ? <TagSummary>[] : _summaries();
    final maxExpense = summaries.fold<double>(
      0,
      (m, s) => s.totalExpense > m ? s.totalExpense : m,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Spending by #Tag'),
        actions: [
          IconButton(
            tooltip: 'Export CSV',
            icon: const Icon(Icons.download),
            onPressed: _isLoading || _error != null ? null : _export,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!),
                  TextButton(onPressed: _load, child: const Text('Retry')),
                ],
              ),
            )
          : Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      for (final p in _TagReportPeriod.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            key: ValueKey('tag_period_${p.name}'),
                            label: Text(_label(p)),
                            selected: _period == p,
                            onSelected: (_) => setState(() => _period = p),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'A transaction with several tags counts under each of them, so totals can overlap.',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: summaries.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: Text(
                              'No tagged transactions yet.\nAdd hashtags like #vacation2026 or #reimbursable to a transaction note.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          itemCount: summaries.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, i) {
                            final s = summaries[i];
                            final trend = _trend(s.tag);
                            final peak = trend.fold<double>(
                              0,
                              (max, p) => p.expense > max ? p.expense : max,
                            );
                            final cap = _caps[s.tag];
                            final current = trend.last.expense;
                            return Column(
                              children: [
                                ListTile(
                                  key: ValueKey('tag_report_${s.tag}'),
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  onTap: () => _openTag(s),
                                  title: Text(
                                    '#${s.tag}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 4),
                                      LinearProgressIndicator(
                                        value: maxExpense > 0
                                            ? s.totalExpense / maxExpense
                                            : 0,
                                        minHeight: 5,
                                        backgroundColor: Colors.grey.withValues(
                                          alpha: 0.15,
                                        ),
                                        color: Colors.red.shade400,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${s.count} transaction${s.count == 1 ? '' : 's'}'
                                        '${s.totalIncome > 0 ? ' · In +$symbol ${fmt.format(s.totalIncome)}' : ''}',
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                    ],
                                  ),
                                  trailing: PopupMenuButton<String>(
                                    tooltip: 'Manage #${s.tag}',
                                    onSelected: (action) =>
                                        _manage(s.tag, action),
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                        value: 'rename',
                                        child: Text('Rename / merge'),
                                      ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: Text('Delete tag'),
                                      ),
                                      PopupMenuItem(
                                        value: 'budget',
                                        child: Text('Monthly budget'),
                                      ),
                                    ],
                                  ),
                                ),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    '-$symbol ${fmt.format(s.totalExpense)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.red.shade700,
                                    ),
                                  ),
                                ),
                                if (cap != null) ...[
                                  const SizedBox(height: 8),
                                  LinearProgressIndicator(
                                    value: (current / cap).clamp(0, 1),
                                    color: current >= cap * 0.8
                                        ? Colors.orange
                                        : Colors.green,
                                  ),
                                  Text(
                                    'Monthly budget: $symbol ${fmt.format(current)} / ${fmt.format(cap)}'
                                    '${current >= cap
                                        ? ' - Limit reached'
                                        : current >= cap * 0.8
                                        ? ' - 80% warning'
                                        : ''}',
                                  ),
                                ],
                                const SizedBox(height: 8),
                                const Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text('Monthly spending trend'),
                                ),
                                for (final point in trend)
                                  Row(
                                    children: [
                                      SizedBox(
                                        width: 42,
                                        child: Text(
                                          DateFormat('MMM').format(point.month),
                                        ),
                                      ),
                                      Expanded(
                                        child: LinearProgressIndicator(
                                          value: peak == 0
                                              ? 0
                                              : point.expense / peak,
                                        ),
                                      ),
                                      SizedBox(
                                        width: 90,
                                        child: Text(
                                          fmt.format(point.expense),
                                          textAlign: TextAlign.right,
                                        ),
                                      ),
                                    ],
                                  ),
                                const SizedBox(height: 16),
                              ],
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
