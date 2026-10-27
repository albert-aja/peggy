import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:peggy/data/models/tag_summary.dart';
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

  @override
  void initState() {
    super.initState();
    _txService = widget.txService ?? TransactionService();
    _load();
  }

  Future<void> _load() async {
    if (widget.txService == null) {
      try {
        await _txService.initialize();
      } catch (_) {
        // Offline / cached data is enough for the report.
      }
    }
    if (mounted) setState(() => _isLoading = false);
  }

  List<TagSummary> _summaries() {
    final now = DateTime.now();
    switch (_period) {
      case _TagReportPeriod.thisMonth:
        return _txService.getTagSummaries(
          start: DateTime(now.year, now.month, 1),
          end: DateTime(now.year, now.month + 1, 0),
        );
      case _TagReportPeriod.last3Months:
        return _txService.getTagSummaries(
          start: DateTime(now.year, now.month - 2, 1),
          end: DateTime(now.year, now.month + 1, 0),
        );
      case _TagReportPeriod.allTime:
        return _txService.getTagSummaries();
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
    final maxExpense = summaries.fold<double>(0, (m, s) => s.totalExpense > m ? s.totalExpense : m);

    return Scaffold(
      appBar: AppBar(title: const Text('Spending by #Tag')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, i) {
                            final s = summaries[i];
                            return ListTile(
                              key: ValueKey('tag_report_${s.tag}'),
                              contentPadding: const EdgeInsets.symmetric(vertical: 4),
                              onTap: () => _openTag(s),
                              title: Text('#${s.tag}', style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  LinearProgressIndicator(
                                    value: maxExpense > 0 ? s.totalExpense / maxExpense : 0,
                                    minHeight: 5,
                                    backgroundColor: Colors.grey.withValues(alpha: 0.15),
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
                              trailing: Text(
                                '-$symbol ${fmt.format(s.totalExpense)}',
                                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red.shade700),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
