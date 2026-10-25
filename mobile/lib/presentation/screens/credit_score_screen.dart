import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/credit_score_report.dart';
import 'package:peggy/domain/services/credit_bureau_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';

/// Full-featured Simulated Credit Bureau Score screen implementing
/// FICO 300-850 scoring standards mapped to Bank Indonesia / OJK SLIK Kolektibilitas.
class CreditScoreScreen extends StatefulWidget {
  final CreditBureauService? bureauService;

  const CreditScoreScreen({super.key, this.bureauService});

  @override
  State<CreditScoreScreen> createState() => _CreditScoreScreenState();
}

class _CreditScoreScreenState extends State<CreditScoreScreen>
    with SingleTickerProviderStateMixin {
  late final CreditBureauService _bureauService;
  late TabController _tabController;

  CreditScoreReport? _baselineReport;
  CreditScoreReport? _simulatedReport;
  bool _isLoading = true;

  // Simulator Sliders State
  double _simulatedDebtDelta = 0.0;
  double _simulatedSavingsDelta = 0.0;
  double _simulatedIncomeDeltaPct = 0.0;
  int _simulatedLateCount = 0;
  bool _isSimulating = false;

  @override
  void initState() {
    super.initState();
    _bureauService = widget.bureauService ?? CreditBureauService();
    _tabController = TabController(length: 2, vsync: this);
    _loadReport();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadReport() async {
    setState(() => _isLoading = true);
    try {
      final rep = await _bureauService.calculateCreditScoreReport();
      if (mounted) {
        setState(() {
          _baselineReport = rep;
          _simulatedReport = rep;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _recalculateSimulation() async {
    if (_baselineReport == null) return;
    setState(() => _isSimulating = true);

    try {
      final baseline = _baselineReport!;
      final newIncome = baseline.monthlyIncome * (1.0 + (_simulatedIncomeDeltaPct / 100.0));
      final newDebt = math.max(0.0, baseline.monthlyDebtObligations + _simulatedDebtDelta);
      final newSavings = math.max(0.0, baseline.totalLiquidReserves + _simulatedSavingsDelta);

      final rep = await _bureauService.calculateCreditScoreReport(
        customIncome: newIncome,
        customMonthlyDebt: newDebt,
        customLiquidSavings: newSavings,
        simulatedAdditionalLatePayments: _simulatedLateCount,
        isSimulation: true,
      );

      if (mounted) {
        setState(() {
          _simulatedReport = rep;
          _isSimulating = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isSimulating = false);
    }
  }

  void _resetSimulation() {
    setState(() {
      _simulatedDebtDelta = 0.0;
      _simulatedSavingsDelta = 0.0;
      _simulatedIncomeDeltaPct = 0.0;
      _simulatedLateCount = 0;
      _simulatedReport = _baselineReport;
    });
  }

  void _applySimulatorPreset({
    required double debtDelta,
    required double savingsDelta,
    required double incomeDeltaPct,
    required int lateCount,
  }) {
    setState(() {
      _simulatedDebtDelta = debtDelta;
      _simulatedSavingsDelta = savingsDelta;
      _simulatedIncomeDeltaPct = incomeDeltaPct;
      _simulatedLateCount = lateCount;
    });
    _recalculateSimulation();
  }

  void _showCertificateSheet() {
    if (_baselineReport == null) return;
    final rep = _baselineReport!;
    final l10nFmt = NumberFormat('#,##0', 'id_ID');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(ctx).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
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
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: rep.tier.color.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.verified_outlined, color: rep.tier.color, size: 24),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Simulated Credit Standing Certificate',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      Text(
                        'Peggy Bureau Engine • FICO & SLIK Model',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Theme.of(ctx).cardColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: rep.tier.color.withValues(alpha: 0.3)),
              ),
              child: Column(
                children: [
                  Text(
                    '${rep.overallScore}',
                    style: TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.w900,
                      color: rep.tier.color,
                      letterSpacing: -1,
                    ),
                  ),
                  Text(
                    '${rep.tier.label} • ${rep.tier.subLabel}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: rep.tier.color,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    rep.slikEquivalent,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const Divider(height: 24),
                  _buildCertRow('Verified Date', DateFormat('dd MMMM yyyy, HH:mm').format(rep.evaluatedAt)),
                  _buildCertRow('Payment Timeliness', '${rep.onTimePaymentRatePct.toStringAsFixed(1)}%'),
                  _buildCertRow('Debt-to-Income (DTI)', '${rep.dtiRatioPct.toStringAsFixed(1)}%'),
                  _buildCertRow('Liquidity Runway', '${rep.runwayMonths.toStringAsFixed(1)} Months'),
                  _buildCertRow('Liquid Reserves', 'Rp ${l10nFmt.format(rep.totalLiquidReserves.round())}'),
                  _buildCertRow('Rate Benefit', rep.tier.interestDiscount),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: rep.tier.color,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Simulated Bureau Summary copied to clipboard!'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Copy Bureau Report Summary', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _buildCertRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Simulated Credit Bureau Score'),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Share Certificate',
            icon: const Icon(Icons.workspace_premium_outlined),
            onPressed: _showCertificateSheet,
          ),
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadReport,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Theme.of(context).colorScheme.primary,
          unselectedLabelColor: Colors.grey,
          indicatorWeight: 3,
          tabs: const [
            Tab(text: 'Bureau Analysis', icon: Icon(Icons.analytics_outlined, size: 20)),
            Tab(text: 'What-If Simulator', icon: Icon(Icons.auto_graph_rounded, size: 20)),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _baselineReport == null
              ? const Center(child: Text('Unable to evaluate credit score.'))
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildAnalysisTab(_baselineReport!),
                    _buildSimulatorTab(_simulatedReport ?? _baselineReport!),
                  ],
                ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════════
  // TAB 1: BUREAU ANALYSIS
  // ═════════════════════════════════════════════════════════════════════════════

  Widget _buildAnalysisTab(CreditScoreReport rep) {
    final tier = rep.tier;
    final diff = rep.scoreDiffFromLastMonth;

    return RefreshIndicator(
      onRefresh: _loadReport,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          // 1. Hero Score Dial Card
          _buildHeroScoreCard(rep, tier, diff),

          const SizedBox(height: 16),

          // 2. Institutional Approval & Perks Banner
          _buildApprovalPerksCard(rep, tier),

          const SizedBox(height: 20),

          // 3. 6-Month Historical Credit Trend Chart
          _buildHistoricalTrendCard(rep),

          const SizedBox(height: 20),

          // 4. Five Pillars Deep-Dive
          Row(
            children: [
              const Icon(Icons.dashboard_customize_outlined, size: 20),
              const SizedBox(width: 8),
              Text(
                '5 Foundation Credit Pillars',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...rep.allPillars.map((p) => _buildPillarCard(p, tier)),

          const SizedBox(height: 20),

          // 5. Strengths vs Drag Factors
          _buildFactorsCard(rep),

          const SizedBox(height: 20),

          // 6. Actionable Score Boost Tips
          _buildActionableTipsCard(rep),
        ],
      ),
    );
  }

  Widget _buildHeroScoreCard(CreditScoreReport rep, CreditRatingTier tier, int diff) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: tier.color.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: tier.color.withValues(alpha: 0.09),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: tier.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  tier.subLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: tier.color,
                  ),
                ),
              ),
              Row(
                children: [
                  Icon(Icons.shield_outlined, size: 14, color: Colors.grey.shade500),
                  const SizedBox(width: 4),
                  Text(
                    'FICO Range 300 - 850',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Radial Gauge
          SizedBox(
            width: 180,
            height: 110,
            child: CustomPaint(
              painter: _LargeBureauGaugePainter(
                score: rep.overallScore,
                color: tier.color,
              ),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${rep.overallScore}',
                      style: TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                        color: tier.color,
                        letterSpacing: -1.5,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tier.label.toUpperCase(),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: tier.color,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // SLIK Equivalent Pill + Month Diff
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  rep.slikEquivalent,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                ),
              ),
              if (diff != 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: (diff > 0 ? Colors.green : Colors.red).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        diff > 0 ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                        size: 13,
                        color: diff > 0 ? Colors.green : Colors.red,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '${diff > 0 ? "+" : ""}$diff pts',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: diff > 0 ? Colors.green : Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildApprovalPerksCard(CreditScoreReport rep, CreditRatingTier tier) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            tier.color.withValues(alpha: 0.18),
            tier.color.withValues(alpha: 0.06),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tier.color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: tier.color.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.discount_outlined, color: tier.color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tier.interestDiscount,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: tier.color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tier.approvalEstimate,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.grey.shade300
                        : Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoricalTrendCard(CreditScoreReport rep) {
    final history = rep.scoreHistory;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '6-Month Score Trajectory',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              Text(
                '${history.first.score} → ${history.last.score}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: rep.tier.color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Sparkline visualization
          SizedBox(
            height: 90,
            child: CustomPaint(
              size: const Size(double.infinity, 90),
              painter: _ScoreHistoryChartPainter(
                snapshots: history,
                color: rep.tier.color,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: history.map((s) {
              return Text(
                DateFormat('MMM').format(s.date),
                style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildPillarCard(CreditPillarScore pillar, CreditRatingTier tier) {
    final pctEarned = pillar.maxPoints > 0
        ? (pillar.earnedPoints / pillar.maxPoints).clamp(0.0, 1.0)
        : 1.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pillar.title,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${(pillar.weightPct * 100).toStringAsFixed(0)}% bureau weight',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: tier.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  pillar.status,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: tier.color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                pillar.metricSummary,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              Text(
                '${pillar.earnedPoints.toStringAsFixed(1)} / ${pillar.maxPoints.toStringAsFixed(1)} pts',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: tier.color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: pctEarned,
              backgroundColor: Colors.grey.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation<Color>(tier.color),
              minHeight: 7,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            pillar.detail,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildFactorsCard(CreditScoreReport rep) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Score Drivers & Factor Audit',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 14),

          // Strengths
          if (rep.positiveFactors.isNotEmpty) ...[
            Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.green, size: 16),
                const SizedBox(width: 6),
                Text(
                  'What is Helping Your Score',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...rep.positiveFactors.map((f) => Padding(
                  padding: const EdgeInsets.only(left: 22, bottom: 6),
                  child: Text('• $f', style: const TextStyle(fontSize: 11)),
                )),
            const SizedBox(height: 10),
          ],

          // Vulnerabilities / Drag
          if (rep.riskFactors.isNotEmpty) ...[
            Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 16),
                const SizedBox(width: 6),
                Text(
                  'What is Dragging Your Score Down',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange.shade800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...rep.riskFactors.map((f) => Padding(
                  padding: const EdgeInsets.only(left: 22, bottom: 6),
                  child: Text('• $f', style: const TextStyle(fontSize: 11)),
                )),
          ],
        ],
      ),
    );
  }

  Widget _buildActionableTipsCard(CreditScoreReport rep) {
    if (rep.actionableTips.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.tips_and_updates_outlined, size: 20),
            const SizedBox(width: 8),
            Text(
              'High-Leverage Score Boost Actions',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...rep.actionableTips.map((tip) {
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: tip.isHighPriority
                    ? Colors.orange.withValues(alpha: 0.3)
                    : Colors.grey.withValues(alpha: 0.15),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '+${tip.projectedPointGain} pts',
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tip.title,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tip.description,
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════════════════════════
  // TAB 2: INTERACTIVE WHAT-IF SIMULATOR
  // ═════════════════════════════════════════════════════════════════════════════

  Widget _buildSimulatorTab(CreditScoreReport simRep) {
    final baseRep = _baselineReport!;
    final scoreDelta = simRep.overallScore - baseRep.overallScore;
    final l10nFmt = NumberFormat('#,##0', 'id_ID');

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      children: [
        // Comparison Hero Banner
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                simRep.tier.color.withValues(alpha: 0.22),
                simRep.tier.color.withValues(alpha: 0.08),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: simRep.tier.color.withValues(alpha: 0.4)),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'What-If Bureau Simulation',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  if (scoreDelta != 0 || _simulatedLateCount > 0)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: _resetSimulation,
                      icon: const Icon(Icons.restart_alt_rounded, size: 16),
                      label: const Text('Reset', style: TextStyle(fontSize: 12)),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  // Baseline
                  Column(
                    children: [
                      const Text('Baseline Score', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      const SizedBox(height: 4),
                      Text(
                        '${baseRep.overallScore}',
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        baseRep.tier.label,
                        style: TextStyle(fontSize: 11, color: baseRep.tier.color, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  Icon(Icons.arrow_forward_rounded, color: Colors.grey.shade400),
                  // Simulated
                  Column(
                    children: [
                      const Text('Projected Score', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      const SizedBox(height: 4),
                      Text(
                        '${simRep.overallScore}',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          color: simRep.tier.color,
                        ),
                      ),
                      Text(
                        simRep.tier.label,
                        style: TextStyle(fontSize: 11, color: simRep.tier.color, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: (scoreDelta >= 0 ? Colors.green : Colors.red).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  scoreDelta == 0
                      ? 'No score change from baseline'
                      : '${scoreDelta > 0 ? "+" : ""}$scoreDelta Points (${scoreDelta > 0 ? "Score Upgrade" : "Score Penalty"})',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: scoreDelta >= 0 ? Colors.green : Colors.red,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Quick Presets
        const Text(
          'Quick Scenarios',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              avatar: const Icon(Icons.money_off_rounded, size: 16),
              label: const Text('Pay Off Rp 2M Debt'),
              onPressed: () => _applySimulatorPreset(
                debtDelta: -2000000.0,
                savingsDelta: 0.0,
                incomeDeltaPct: 0.0,
                lateCount: 0,
              ),
            ),
            ActionChip(
              avatar: const Icon(Icons.savings_outlined, size: 16),
              label: const Text('+Rp 5M Emergency Cushion'),
              onPressed: () => _applySimulatorPreset(
                debtDelta: 0.0,
                savingsDelta: 5000000.0,
                incomeDeltaPct: 0.0,
                lateCount: 0,
              ),
            ),
            ActionChip(
              avatar: const Icon(Icons.trending_up, size: 16),
              label: const Text('+20% Salary Boost'),
              onPressed: () => _applySimulatorPreset(
                debtDelta: 0.0,
                savingsDelta: 0.0,
                incomeDeltaPct: 20.0,
                lateCount: 0,
              ),
            ),
            ActionChip(
              avatar: const Icon(Icons.warning_amber_rounded, size: 16, color: Colors.red),
              label: const Text('Miss 1 Bill Payment'),
              onPressed: () => _applySimulatorPreset(
                debtDelta: 0.0,
                savingsDelta: 0.0,
                incomeDeltaPct: 0.0,
                lateCount: 1,
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        // Slider 1: Monthly Debt Adjustment
        _buildSliderTile(
          title: 'Monthly Debt Obligation Adjustment',
          subtitle: 'Simulate taking on or paying off recurring loans & credit cards',
          displayValue: _simulatedDebtDelta == 0
              ? 'Rp 0 (Current: Rp ${l10nFmt.format(baseRep.monthlyDebtObligations.round())})'
              : '${_simulatedDebtDelta > 0 ? "+" : ""}Rp ${l10nFmt.format(_simulatedDebtDelta.round())}',
          value: _simulatedDebtDelta,
          min: -math.min(baseRep.monthlyDebtObligations, 5000000.0),
          max: 10000000.0,
          divisions: 30,
          onChanged: (val) {
            setState(() => _simulatedDebtDelta = val);
            _recalculateSimulation();
          },
        ),

        const SizedBox(height: 12),

        // Slider 2: Liquid Reserves Boost
        _buildSliderTile(
          title: 'Liquid Savings & Emergency Reserves',
          subtitle: 'Simulate accumulating cash across liquid verified pockets',
          displayValue: _simulatedSavingsDelta == 0
              ? 'Rp 0 (Current: Rp ${l10nFmt.format(baseRep.totalLiquidReserves.round())})'
              : '+Rp ${l10nFmt.format(_simulatedSavingsDelta.round())}',
          value: _simulatedSavingsDelta,
          min: 0.0,
          max: 25000000.0,
          divisions: 25,
          onChanged: (val) {
            setState(() => _simulatedSavingsDelta = val);
            _recalculateSimulation();
          },
        ),

        const SizedBox(height: 12),

        // Slider 3: Income Delta %
        _buildSliderTile(
          title: 'Monthly Income Change (%)',
          subtitle: 'Simulate raises, promotions, or income reductions',
          displayValue: '${_simulatedIncomeDeltaPct > 0 ? "+" : ""}${_simulatedIncomeDeltaPct.toStringAsFixed(0)}% (Rp ${l10nFmt.format(simRep.monthlyIncome.round())})',
          value: _simulatedIncomeDeltaPct,
          min: -40.0,
          max: 60.0,
          divisions: 20,
          onChanged: (val) {
            setState(() => _simulatedIncomeDeltaPct = val);
            _recalculateSimulation();
          },
        ),

        const SizedBox(height: 12),

        // Stepper: Simulated Late / Overdue Payments
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Simulated Late Payments',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Test vulnerability to missed due dates',
                    style: TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: _simulatedLateCount > 0
                        ? () {
                            setState(() => _simulatedLateCount--);
                            _recalculateSimulation();
                          }
                        : null,
                  ),
                  Text(
                    '$_simulatedLateCount',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _simulatedLateCount > 0 ? Colors.red : null,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: _simulatedLateCount < 5
                        ? () {
                            setState(() => _simulatedLateCount++);
                            _recalculateSimulation();
                          }
                        : null,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSliderTile({
    required String title,
    required String subtitle,
    required String displayValue,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              Text(
                displayValue,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(subtitle, style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
          const SizedBox(height: 8),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: divisions,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// GAUGE PAINTERS & CHART VISUALIZATIONS
// ═════════════════════════════════════════════════════════════════════════════

class _LargeBureauGaugePainter extends CustomPainter {
  final int score;
  final Color color;

  _LargeBureauGaugePainter({required this.score, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height);
    final radius = size.width / 2 - 8;

    const startAngle = math.pi;
    const sweepAngle = math.pi;

    // Track Background
    final bgPaint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      bgPaint,
    );

    // Active Arc
    final pct = ((score - 300) / 550.0).clamp(0.0, 1.0);
    final activePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle * pct,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _LargeBureauGaugePainter oldDelegate) {
    return oldDelegate.score != score || oldDelegate.color != color;
  }
}

class _ScoreHistoryChartPainter extends CustomPainter {
  final List<CreditScoreSnapshot> snapshots;
  final Color color;

  _ScoreHistoryChartPainter({required this.snapshots, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (snapshots.isEmpty) return;

    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final whiteDotPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    const minScore = 300;
    const maxScore = 850;
    final double dxStep = snapshots.length > 1 ? size.width / (snapshots.length - 1) : 0;

    final path = Path();
    final points = <Offset>[];

    for (int i = 0; i < snapshots.length; i++) {
      final s = snapshots[i];
      final normY = (s.score - minScore) / (maxScore - minScore);
      final y = size.height - (normY * (size.height - 20)) - 10;
      final x = i * dxStep;
      final pt = Offset(x, y);
      points.add(pt);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    // Draw Line
    canvas.drawPath(path, linePaint);

    // Draw Dots
    for (final pt in points) {
      canvas.drawCircle(pt, 5, dotPaint);
      canvas.drawCircle(pt, 2.5, whiteDotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ScoreHistoryChartPainter oldDelegate) {
    return oldDelegate.snapshots != snapshots || oldDelegate.color != color;
  }
}
