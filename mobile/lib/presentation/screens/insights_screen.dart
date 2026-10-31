import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/transaction_service.dart';
// import 'package:peggy/domain/services/score_formula/insight_signal.dart';
import 'package:peggy/domain/services/score_formula/scoring_engine.dart';
import 'package:peggy/domain/services/score_formula/signal_builder.dart';
import 'package:peggy/domain/services/score_formula/rule_engine.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/what_if_simulation_screen.dart';
import 'package:peggy/presentation/screens/future_planner_screen.dart';
import 'package:peggy/presentation/widgets/ai_diagnostics_card.dart';
import 'package:peggy/presentation/widgets/credit_score_card.dart';
import 'package:peggy/domain/services/ai/ai_models.dart';
import 'package:peggy/presentation/screens/local_personalization_screen.dart';
import 'package:peggy/presentation/screens/tag_report_screen.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/transaction_search_filter.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/presentation/widgets/pocket_type_filter_bar.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  final TransactionService _service = TransactionService();
  late DateTime _month;
  bool _isLoading = false;
  PocketType? _filterPocketType;

  @override
  void initState() {
    super.initState();
    _month = DateTime.now();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      await _service.initialize();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _prevMonth() => setState(() => _month = DateTime(_month.year, _month.month - 1));
  void _nextMonth() {
    final next = DateTime(_month.year, _month.month + 1);
    if (!next.isAfter(DateTime.now())) setState(() => _month = next);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Provider.of<ThemeProvider>(context);
    final symbol = theme.currencySymbol;

    final allMonthTx = _service.getMonthTransactions(_month);
    final pockets = PocketService().getAll();
    final pocketTypes = <int, PocketType>{
      for (final p in pockets)
        if (int.tryParse(p.id) != null) int.parse(p.id): p.type,
    };

    final pocketTypeStats = <PocketType?, (int, double)>{};
    for (final pt in [null, PocketType.cash, PocketType.bank, PocketType.ewallet]) {
      final txs = allMonthTx
          .where((t) => TransactionSearchFilter.matchesPocketType(t, pt, pocketTypes))
          .toList();
      final count = txs.length;
      final net = txs.fold<double>(0.0, (sum, t) => sum + (t.isIncome ? t.amount : -t.amount));
      pocketTypeStats[pt] = (count, net);
    }

    final monthTx = _filterPocketType == null
        ? allMonthTx
        : allMonthTx
            .where((t) => TransactionSearchFilter.matchesPocketType(t, _filterPocketType, pocketTypes))
            .toList();

    final income = monthTx
        .where((t) => !t.isVoided && !t.isDeleted && t.type == TransactionType.income)
        .fold<double>(0.0, (sum, t) => sum + t.amount);
    final expense = monthTx
        .where((t) => !t.isVoided && !t.isDeleted && t.type == TransactionType.expense)
        .fold<double>(0.0, (sum, t) => sum + t.amount);
    final net = income - expense;

    final prevMonth = DateTime(_month.year, _month.month - 1);
    final prevAllTx = _service.getMonthTransactions(prevMonth);
    final prevExpense = (_filterPocketType == null
            ? prevAllTx
            : prevAllTx.where((t) => TransactionSearchFilter.matchesPocketType(t, _filterPocketType, pocketTypes)))
        .where((t) => !t.isVoided && !t.isDeleted && t.type == TransactionType.expense)
        .fold<double>(0.0, (sum, t) => sum + t.amount);

    final byCategory = <String, double>{};
    for (final t in monthTx.where((t) => !t.isVoided && !t.isDeleted && t.type == TransactionType.expense)) {
      if (t.isSplit && t.splits != null && t.splits!.isNotEmpty) {
        for (final s in t.splits!) {
          byCategory[s.category] = (byCategory[s.category] ?? 0.0) + s.amount;
        }
      } else {
        byCategory[t.category] = (byCategory[t.category] ?? 0.0) + t.amount;
      }
    }
    final sortedCategories = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final score = _computeScore(income, expense, prevExpense, monthTx);
    final level = getLevel(score);

    final financialCtx = FinancialContext(
      totalIncome: income,
      totalExpense: expense,
      netSavings: net,
      currencySymbol: symbol,
      categorySpending: byCategory,
      pocketBalances: const [],
      recentTransactions: monthTx
          .map((t) => '${t.title}: $symbol ${t.amount.toStringAsFixed(0)} (${t.category})')
          .toList(),
      month: _month,
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: Colors.white,
        title: Text(
          l10n.financialHealth,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
        ),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Spending by #Tag',
            icon: const Icon(Icons.tag, color: Colors.white),
            onPressed: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => TagReportScreen(txService: _service),
            )),
          ),
          IconButton(
            tooltip: 'Device-local patterns and memory',
            icon: const Icon(Icons.memory, color: Colors.white),
            onPressed: () => Navigator.push(context, MaterialPageRoute<void>(
                builder: (_) => const LocalPersonalizationScreen())),
          ),
          IconButton(icon: const Icon(Icons.refresh, color: Colors.white), onPressed: _load),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 100),
                children: [
                  // Month selector
                  _MonthSelector(
                    month: _month,
                    onPrev: _prevMonth,
                    onNext: _nextMonth,
                  ),
                  const SizedBox(height: 8),

                  // Pocket Type Filter Bar
                  PocketTypeFilterBar(
                    selected: _filterPocketType,
                    stats: pocketTypeStats,
                    currencyCode: theme.currency,
                    onChanged: (type) => setState(() => _filterPocketType = type),
                  ),
                  const SizedBox(height: 8),

                  // Health score card
                  _ScoreCard(score: score, level: level, l10n: l10n),

                  const SizedBox(height: 10),

                  // AI Diagnostics card
                  AiDiagnosticsCard(
                    key: ValueKey('ai_diag_${_month.year}_${_month.month}'),
                    financialContext: financialCtx,
                  ),

                  const SizedBox(height: 12),

                  // Simulated Credit Bureau Score Card
                  const CreditScoreCard(),

                  const SizedBox(height: 12),

                  // Budget alerts banner
                  _BudgetAlertsBanner(
                    income: income,
                    expense: expense,
                    prevExpense: prevExpense,
                    sortedCategories: sortedCategories,
                    symbol: symbol,
                  ),

                  const SizedBox(height: 16),

                  // Summary cards
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      l10n.monthlyOverview,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _SummaryRow(
                    income: income,
                    expense: expense,
                    net: net,
                    symbol: symbol,
                    l10n: l10n,
                  ),

                  const SizedBox(height: 20),

                  // Income vs Expense bar
                  if (income > 0 || expense > 0) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        l10n.incomeVsExpense,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _IncomeExpenseBar(
                      income: income,
                      expense: expense,
                      symbol: symbol,
                      l10n: l10n,
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Spending Trend Charts (Daily / Weekly)
                  if (expense > 0) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'Spending Trend',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _SpendingTrendChart(
                      month: _month,
                      transactions: monthTx,
                      symbol: symbol,
                      totalExpense: expense,
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Category breakdown
                  if (sortedCategories.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        l10n.topSpending,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _CategoryBreakdown(
                      categories: sortedCategories,
                      maxAmount: sortedCategories.first.value,
                      symbol: symbol,
                      totalExpense: expense,
                    ),
                  ] else
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(Icons.bar_chart, size: 48, color: Colors.grey[300]),
                            const SizedBox(height: 12),
                            Text(
                              l10n.noData,
                              style: TextStyle(color: Colors.grey[500]),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.cardBorder),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      leading: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.primaryNavy.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.event_available_outlined, color: AppColors.primaryNavy),
                      ),
                      title: const Text(
                        'Future Balance & Purchase Planner',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      subtitle: const Text(
                        'Project dated balances and compare purchase timing.',
                        style: TextStyle(fontSize: 12),
                      ),
                      trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const FuturePlannerScreen()),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // What-If Simulation Action Card
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primaryNavy, AppColors.primaryCobalt],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryNavy.withValues(alpha: 0.25),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.auto_graph_rounded, color: Colors.white, size: 22),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'What-If Simulator',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Simulate budget trims, inflation, and cash shocks.',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.8),
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.primaryNavy,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const WhatIfSimulationScreen(),
                                ),
                              );
                            },
                            child: const Text('Simulate', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  double _computeScore(
    double income,
    double expense,
    double prevExpense,
    List<Transaction> txList,
  ) {
    if (txList.isEmpty || income == 0) return 0.0;
    final lastDate = txList.first.date;
    try {
      final signal = buildFoodSpendingSignal(
        currentSpending: expense,
        previousSpending: prevExpense,
        budget: income,
        transactionCount: txList.length,
        lastTransactionDate: lastDate,
      );
      return calculateScore(signal).clamp(0.0, 1.0);
    } catch (_) {
      return 0.0;
    }
  }
}

// ─── Month selector ────────────────────────────────────────────────────────

class _MonthSelector extends StatelessWidget {
  final DateTime month;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  const _MonthSelector({
    required this.month,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final isCurrentMonth = month.year == DateTime.now().year &&
        month.month == DateTime.now().month;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left, color: AppColors.primaryNavy),
              onPressed: onPrev,
            ),
            Text(
              DateFormat('MMMM yyyy').format(month),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primaryNavy),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: isCurrentMonth ? null : onNext,
              color: isCurrentMonth ? Colors.grey[300] : AppColors.primaryNavy,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Health score card ─────────────────────────────────────────────────────

class _ScoreCard extends StatelessWidget {
  final double score;
  final int level;
  final AppLocalizations l10n;

  const _ScoreCard({required this.score, required this.level, required this.l10n});

  Color get _levelColor {
    switch (level) {
      case 1: return AppColors.incomeGreen;
      case 2: return Colors.lightGreen;
      case 3: return Colors.orange;
      default: return AppColors.expenseRed;
    }
  }

  String get _levelLabel {
    switch (level) {
      case 1: return 'Excellent';
      case 2: return 'Good';
      case 3: return 'Warning';
      default: return 'Alert';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            l10n.financialHealth,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 16),
          RepaintBoundary(
            child: CustomPaint(
              size: const Size(160, 90),
              painter: _GaugePainter(score: score, color: _levelColor),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: _levelColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _levelLabel,
              style: TextStyle(
                color: _levelColor,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Score: ${(score * 100).toStringAsFixed(0)} / 100',
            style: TextStyle(color: Colors.grey[500], fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double score;
  final Color color;

  _GaugePainter({required this.score, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height;
    final r = size.width / 2 - 8;

    final bgPaint = Paint()
      ..color = Colors.grey[200]!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    final fgPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    // Background arc (half circle)
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      math.pi,
      math.pi,
      false,
      bgPaint,
    );

    // Foreground arc based on score (inverted: low score = good)
    final sweep = math.pi * (1.0 - score);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      math.pi,
      sweep,
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(_GaugePainter old) => old.score != score;
}

// ─── Summary row ───────────────────────────────────────────────────────────

class _SummaryRow extends StatelessWidget {
  final double income;
  final double expense;
  final double net;
  final String symbol;
  final AppLocalizations l10n;

  const _SummaryRow({
    required this.income,
    required this.expense,
    required this.net,
    required this.symbol,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(child: _SummaryCard(
            label: l10n.income,
            amount: income,
            symbol: symbol,
            color: Colors.green,
            icon: Icons.arrow_downward,
          )),
          const SizedBox(width: 8),
          Expanded(child: _SummaryCard(
            label: l10n.expense,
            amount: expense,
            symbol: symbol,
            color: Colors.red,
            icon: Icons.arrow_upward,
          )),
          const SizedBox(width: 8),
          Expanded(child: _SummaryCard(
            label: l10n.balance,
            amount: net,
            symbol: symbol,
            color: net >= 0 ? Colors.blue : Colors.orange,
            icon: net >= 0 ? Icons.trending_up : Icons.trending_down,
          )),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final double amount;
  final String symbol;
  final Color color;
  final IconData icon;

  const _SummaryCard({
    required this.label,
    required this.amount,
    required this.symbol,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 11)),
          const SizedBox(height: 2),
          Text(
            '$symbol ${amount.abs().toStringAsFixed(0)}',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// ─── Income vs Expense bar ─────────────────────────────────────────────────

class _IncomeExpenseBar extends StatelessWidget {
  final double income;
  final double expense;
  final String symbol;
  final AppLocalizations l10n;

  const _IncomeExpenseBar({
    required this.income,
    required this.expense,
    required this.symbol,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    final total = income + expense;
    final incomeFraction = total > 0 ? income / total : 0.5;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: 20,
                  child: Row(
                    children: [
                      Flexible(
                        flex: (incomeFraction * 100).round(),
                        child: Container(color: Colors.green),
                      ),
                      Flexible(
                        flex: ((1 - incomeFraction) * 100).round(),
                        child: Container(color: Colors.red[400]),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: [
                    Container(width: 12, height: 12, color: Colors.green,
                        margin: const EdgeInsets.only(right: 6)),
                    Text('${l10n.income}: $symbol ${income.toStringAsFixed(0)}',
                        style: const TextStyle(fontSize: 13)),
                  ]),
                  Row(children: [
                    Container(width: 12, height: 12, color: Colors.red[400],
                        margin: const EdgeInsets.only(right: 6)),
                    Text('${l10n.expense}: $symbol ${expense.toStringAsFixed(0)}',
                        style: const TextStyle(fontSize: 13)),
                  ]),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Category breakdown ────────────────────────────────────────────────────

class _CategoryBreakdown extends StatelessWidget {
  final List<MapEntry<String, double>> categories;
  final double maxAmount;
  final String symbol;
  final double totalExpense;

  const _CategoryBreakdown({
    required this.categories,
    required this.maxAmount,
    required this.symbol,
    required this.totalExpense,
  });

  static const _colors = [
    Colors.orange,
    Colors.blue,
    Colors.purple,
    Colors.red,
    Colors.teal,
    Colors.pink,
    Colors.indigo,
    Colors.brown,
  ];

  @override
  Widget build(BuildContext context) {
    final top = categories.take(8).toList();
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: List.generate(top.length, (i) {
            final entry = top[i];
            final fraction = maxAmount > 0 ? entry.value / maxAmount : 0.0;
            final pct = totalExpense > 0
                ? (entry.value / totalExpense * 100).toStringAsFixed(1)
                : '0';
            final color = _colors[i % _colors.length];
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        entry.key,
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        '$symbol ${entry.value.toStringAsFixed(0)}  ($pct%)',
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: fraction,
                      minHeight: 8,
                      backgroundColor: color.withValues(alpha: 0.15),
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}

// ─── Budget alerts banner ──────────────────────────────────────────────────

class _BudgetAlertItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool isPositive;

  const _BudgetAlertItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.isPositive = false,
  });
}

class _BudgetAlertsBanner extends StatelessWidget {
  final double income;
  final double expense;
  final double prevExpense;
  final List<MapEntry<String, double>> sortedCategories;
  final String symbol;

  const _BudgetAlertsBanner({
    required this.income,
    required this.expense,
    required this.prevExpense,
    required this.sortedCategories,
    required this.symbol,
  });

  List<_BudgetAlertItem> _buildAlerts() {
    final alerts = <_BudgetAlertItem>[];

    if (income > 0 && expense > income) {
      alerts.add(_BudgetAlertItem(
        title: 'Overspending Alert',
        subtitle: 'Expenses exceed income by $symbol ${(expense - income).toStringAsFixed(0)}',
        icon: Icons.warning_rounded,
        color: Colors.red,
      ));
    } else if (income > 0 && expense >= 0.8 * income) {
      alerts.add(_BudgetAlertItem(
        title: 'Budget Pace Warning',
        subtitle: 'You have consumed ${(expense / income * 100).toStringAsFixed(0)}% of monthly income',
        icon: Icons.speed_rounded,
        color: Colors.orange,
      ));
    }

    if (sortedCategories.isNotEmpty && expense > 0) {
      final top = sortedCategories.first;
      final pct = (top.value / expense * 100);
      if (pct >= 40) {
        alerts.add(_BudgetAlertItem(
          title: 'High Category Concentration',
          subtitle: '${top.key} accounts for ${pct.toStringAsFixed(0)}% of all spending',
          icon: Icons.pie_chart_rounded,
          color: Colors.deepOrange,
        ));
      }
    }

    if (prevExpense > 0 && expense > prevExpense * 1.25) {
      alerts.add(_BudgetAlertItem(
        title: 'Spending Surge',
        subtitle: 'Spending is over 25% higher than the previous month',
        icon: Icons.trending_up_rounded,
        color: Colors.amber[800]!,
      ));
    }

    if (alerts.isEmpty) {
      alerts.add(_BudgetAlertItem(
        title: 'Finances On Track',
        subtitle: income > 0
            ? 'Expenses are ${(expense / income * 100).toStringAsFixed(0)}% of income. Great pacing!'
            : 'Spending remains within safe parameters.',
        icon: Icons.check_circle_rounded,
        color: Colors.green,
        isPositive: true,
      ));
    }

    return alerts;
  }

  @override
  Widget build(BuildContext context) {
    final alerts = _buildAlerts();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: alerts.map((alert) {
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: alert.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: alert.color.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: alert.color.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(alert.icon, color: alert.color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        alert.title,
                        style: TextStyle(
                          color: alert.color,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        alert.subtitle,
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ─── Spending trend chart (Daily & Weekly) ─────────────────────────────────

enum _TrendMode { daily, weekly }

class _SpendingTrendChart extends StatefulWidget {
  final DateTime month;
  final List<Transaction> transactions;
  final String symbol;
  final double totalExpense;

  const _SpendingTrendChart({
    required this.month,
    required this.transactions,
    required this.symbol,
    required this.totalExpense,
  });

  @override
  State<_SpendingTrendChart> createState() => _SpendingTrendChartState();
}

class _SpendingTrendChartState extends State<_SpendingTrendChart> {
  _TrendMode _mode = _TrendMode.daily;
  int? _selectedBarIndex;

  @override
  Widget build(BuildContext context) {
    final expenses = widget.transactions
        .where((t) => t.type == TransactionType.expense)
        .toList();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Mode selector
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SegmentedButton<_TrendMode>(
                  segments: const [
                    ButtonSegment(
                      value: _TrendMode.daily,
                      label: Text('Daily', style: TextStyle(fontSize: 12)),
                    ),
                    ButtonSegment(
                      value: _TrendMode.weekly,
                      label: Text('Weekly', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (set) {
                    setState(() {
                      _mode = set.first;
                      _selectedBarIndex = null;
                    });
                  },
                ),
                if (_selectedBarIndex != null)
                  TextButton(
                    onPressed: () => setState(() => _selectedBarIndex = null),
                    child: const Text('Reset', style: TextStyle(fontSize: 11)),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            // Content according to mode
            if (_mode == _TrendMode.daily)
              _buildDailyChart(expenses)
            else
              _buildWeeklyChart(expenses),
          ],
        ),
      ),
    );
  }

  Widget _buildDailyChart(List<Transaction> expenses) {
    final daysInMonth = DateTime(widget.month.year, widget.month.month + 1, 0).day;
    final dailyTotals = List<double>.filled(daysInMonth + 1, 0.0);

    for (final tx in expenses) {
      if (tx.date.day <= daysInMonth) {
        dailyTotals[tx.date.day] += tx.amount;
      }
    }

    double maxDaily = 0.0;
    for (int d = 1; d <= daysInMonth; d++) {
      if (dailyTotals[d] > maxDaily) maxDaily = dailyTotals[d];
    }
    if (maxDaily == 0) maxDaily = 1.0;

    final selectedDay = _selectedBarIndex;
    final selectedAmount = (selectedDay != null && selectedDay <= daysInMonth)
        ? dailyTotals[selectedDay]
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (selectedDay != null)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.calendar_today, size: 14, color: Theme.of(context).primaryColor),
                const SizedBox(width: 6),
                Text(
                  'Day $selectedDay: ${widget.symbol} ${(selectedAmount ?? 0).toStringAsFixed(0)}',
                  style: TextStyle(
                    color: Theme.of(context).primaryColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        SizedBox(
          height: 140,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(daysInMonth, (index) {
                final day = index + 1;
                final amount = dailyTotals[day];
                final fraction = amount / maxDaily;
                final isSelected = selectedDay == day;
                final isPeak = amount == maxDaily && maxDaily > 0;

                final barColor = isSelected
                    ? Theme.of(context).primaryColor
                    : (isPeak
                        ? Colors.deepOrange
                        : (amount > 0 ? Colors.blue.withValues(alpha: 0.7) : Colors.grey[200]!));

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedBarIndex = (_selectedBarIndex == day) ? null : day;
                    });
                  },
                  child: Container(
                    width: 18,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          height: math.max(6.0, fraction * 105),
                          decoration: BoxDecoration(
                            color: barColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          day % 5 == 0 || day == 1 || day == daysInMonth ? '$day' : '·',
                          style: TextStyle(
                            fontSize: 10,
                            color: isSelected ? Theme.of(context).primaryColor : Colors.grey[600],
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWeeklyChart(List<Transaction> expenses) {
    final daysInMonth = DateTime(widget.month.year, widget.month.month + 1, 0).day;
    final weekTotals = [0.0, 0.0, 0.0, 0.0, 0.0];

    for (final tx in expenses) {
      final day = tx.date.day;
      if (day <= 7) {
        weekTotals[0] += tx.amount;
      } else if (day <= 14) {
        weekTotals[1] += tx.amount;
      } else if (day <= 21) {
        weekTotals[2] += tx.amount;
      } else if (day <= 28) {
        weekTotals[3] += tx.amount;
      } else {
        weekTotals[4] += tx.amount;
      }
    }

    final hasWeek5 = daysInMonth > 28;
    final weekCount = hasWeek5 ? 5 : 4;
    double maxWeek = 0.0;
    for (int w = 0; w < weekCount; w++) {
      if (weekTotals[w] > maxWeek) maxWeek = weekTotals[w];
    }
    if (maxWeek == 0) maxWeek = 1.0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(weekCount, (i) {
        final amount = weekTotals[i];
        final fraction = amount / maxWeek;
        final pct = widget.totalExpense > 0
            ? (amount / widget.totalExpense * 100).toStringAsFixed(0)
            : '0';

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              children: [
                Text(
                  '$pct%',
                  style: TextStyle(fontSize: 11, color: Colors.grey[600], fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Container(
                  height: math.max(8.0, fraction * 95),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Theme.of(context).primaryColor,
                        Theme.of(context).primaryColor.withValues(alpha: 0.6),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'W${i + 1}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                ),
                const SizedBox(height: 2),
                Text(
                  '${widget.symbol} ${(amount / 1000).toStringAsFixed(0)}k',
                  style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}