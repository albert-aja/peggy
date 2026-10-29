import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:peggy/data/models/simulation_scenario.dart';
import 'package:peggy/domain/services/what_if_simulation_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';

class WhatIfSimulationScreen extends StatefulWidget {
  final SimulationScenario? initialScenario;
  final WhatIfSimulationService? simulationService;
  final bool enableScenarioHandoff;

  const WhatIfSimulationScreen({
    super.key,
    this.initialScenario,
    this.simulationService,
    this.enableScenarioHandoff = false,
  });

  @override
  State<WhatIfSimulationScreen> createState() => _WhatIfSimulationScreenState();
}

class _WhatIfSimulationScreenState extends State<WhatIfSimulationScreen>
    with SingleTickerProviderStateMixin {
  late final WhatIfSimulationService _simulationService;

  late SimulationScenario _currentScenario;
  SimulationResult? _simulationResult;
  bool _isLoading = true;
  String? _activePresetId;

  // Controllers
  final TextEditingController _sideIncomeController = TextEditingController();
  final TextEditingController _shockAmountController = TextEditingController();
  final TextEditingController _targetGoalController = TextEditingController();

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _simulationService = widget.simulationService ?? WhatIfSimulationService();
    _tabController = TabController(length: 4, vsync: this);

    _currentScenario = widget.initialScenario ??
        const SimulationScenario(
          id: 'custom_active',
          name: 'Custom Scenario',
        );

    _syncControllersFromScenario();
    _recalculateSimulation();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _sideIncomeController.dispose();
    _shockAmountController.dispose();
    _targetGoalController.dispose();
    super.dispose();
  }

  void _syncControllersFromScenario() {
    if (_currentScenario.incomeFixedDelta > 0) {
      _sideIncomeController.text = _currentScenario.incomeFixedDelta.toStringAsFixed(0);
    } else {
      _sideIncomeController.text = '';
    }

    if (_currentScenario.oneTimeShockAmount > 0) {
      _shockAmountController.text = _currentScenario.oneTimeShockAmount.toStringAsFixed(0);
    } else {
      _shockAmountController.text = '';
    }

    if (_currentScenario.targetGoalAmount != null && _currentScenario.targetGoalAmount! > 0) {
      _targetGoalController.text = _currentScenario.targetGoalAmount!.toStringAsFixed(0);
    } else {
      _targetGoalController.text = '';
    }
  }

  Future<void> _recalculateSimulation() async {
    setState(() => _isLoading = true);
    try {
      final res = await _simulationService.runSimulation(scenario: _currentScenario);
      if (mounted) {
        setState(() {
          _simulationResult = res;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _applyPreset(SimulationScenario preset) {
    HapticFeedback.lightImpact();
    setState(() {
      _activePresetId = preset.id;
      _currentScenario = preset.copyWith(id: 'active_scenario');
      _syncControllersFromScenario();
    });
    _recalculateSimulation();
  }

  void _resetToBaseline() {
    HapticFeedback.mediumImpact();
    setState(() {
      _activePresetId = null;
      _currentScenario = const SimulationScenario(
        id: 'baseline',
        name: 'Baseline Reality',
      );
      _syncControllersFromScenario();
    });
    _recalculateSimulation();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Reset to baseline actual financial parameters'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _updateIncomeDeltaPct(double val) {
    setState(() {
      _activePresetId = null;
      _currentScenario = _currentScenario.copyWith(incomeDeltaPct: val);
    });
    _recalculateSimulation();
  }

  void _updateCategoryCut(String catId, double cutPct) {
    final updated = Map<String, double>.from(_currentScenario.categoryExpenseCutPcts);
    if (cutPct.abs() < 0.1) {
      updated.remove(catId);
    } else {
      updated[catId] = cutPct;
    }

    setState(() {
      _activePresetId = null;
      _currentScenario = _currentScenario.copyWith(categoryExpenseCutPcts: updated);
    });
    _recalculateSimulation();
  }

  void _addRecurringCommitment(String title, double amount, String category) {
    final newItem = SimulationRecurringExpense(
      id: 'rec_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      amount: amount,
      category: category,
    );

    final updated = List<SimulationRecurringExpense>.from(_currentScenario.addedRecurringExpenses)..add(newItem);

    setState(() {
      _activePresetId = null;
      _currentScenario = _currentScenario.copyWith(addedRecurringExpenses: updated);
    });
    _recalculateSimulation();
  }

  void _removeRecurringCommitment(String id) {
    final updated = _currentScenario.addedRecurringExpenses.where((e) => e.id != id).toList();
    setState(() {
      _activePresetId = null;
      _currentScenario = _currentScenario.copyWith(addedRecurringExpenses: updated);
    });
    _recalculateSimulation();
  }

  String _formatMoney(double val, String symbol) {
    final formatter = NumberFormat('#,###', 'id_ID');
    final formatted = formatter.format(val.abs());
    final sign = val < 0 ? '-' : '';
    return '$sign$symbol$formatted';
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final symbol = themeProvider.currencySymbol;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'What-If Simulator',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              'Predict cashflow outcomes before spending',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          if (widget.enableScenarioHandoff)
            IconButton(
              icon: const Icon(Icons.call_made_rounded),
              tooltip: 'Use scenario in Future Planner',
              onPressed: () => Navigator.of(context).pop(_currentScenario),
            ),
          IconButton(
            icon: const Icon(Icons.bookmark_outline),
            tooltip: 'Saved Scenarios',
            onPressed: _showSavedScenariosSheet,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reset to Baseline',
            onPressed: _resetToBaseline,
          ),
        ],
      ),
      body: _isLoading && _simulationResult == null
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                // 1. Quick Preset Scenarios Row
                SliverToBoxAdapter(
                  child: _buildPresetChipsSection(),
                ),

                // 2. Projected Financial Impact Hero Card
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: _buildHeroImpactCard(symbol, isDark),
                  ),
                ),

                // 3. 12-Month Accumulation Trajectory Chart
                if (_simulationResult != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: _buildTrajectoryVisualizer(symbol, isDark),
                    ),
                  ),

                // 4. Scenario Adjustments Tabs
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12, left: 16, right: 16),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isDark ? Colors.grey.shade900 : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: TabBar(
                        controller: _tabController,
                        indicatorSize: TabBarIndicatorSize.tab,
                        indicator: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        labelColor: Colors.white,
                        unselectedLabelColor: Colors.grey.shade600,
                        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                        tabs: const [
                          Tab(text: 'Income'),
                          Tab(text: 'Categories'),
                          Tab(text: 'Commitments'),
                          Tab(text: 'Goals/Shocks'),
                        ],
                      ),
                    ),
                  ),
                ),

                // 5. Active Tab Adjustment Panel
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: _buildActiveTabPanel(symbol, isDark),
                  ),
                ),

                // 6. Explainable AI & Diagnostic Observations
                if (_simulationResult != null && _simulationResult!.keyObservations.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      child: _buildDiagnosticObservationsCard(isDark),
                    ),
                  ),

                // 7. Save Scenario Action Bar
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                    child: ElevatedButton.icon(
                      onPressed: _showSaveScenarioDialog,
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Save Current Scenario Preset'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  // ─── 1. Quick Preset Chips ──────────────────────────────────────────────────

  Widget _buildPresetChipsSection() {
    final presets = _simulationService.getPresetScenarios();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Text(
            'Quick-Test Scenarios',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 0.5),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: presets.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final preset = presets[index];
              final isSelected = _activePresetId == preset.id;
              return FilterChip(
                selected: isSelected,
                showCheckmark: false,
                avatar: Icon(
                  _getPresetIcon(preset.id),
                  size: 16,
                  color: isSelected ? Colors.white : Colors.teal,
                ),
                label: Text(preset.name),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? Colors.white : null,
                ),
                backgroundColor: Colors.teal.withOpacity(0.08),
                selectedColor: Colors.teal,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: isSelected ? Colors.teal : Colors.teal.withOpacity(0.25),
                  ),
                ),
                onSelected: (_) => _applyPreset(preset),
              );
            },
          ),
        ),
      ],
    );
  }

  IconData _getPresetIcon(String presetId) {
    if (presetId.contains('discretionary')) return Icons.content_cut_rounded;
    if (presetId.contains('hustle')) return Icons.trending_up_rounded;
    if (presetId.contains('vehicle')) return Icons.directions_car_rounded;
    if (presetId.contains('inflation')) return Icons.local_fire_department_rounded;
    return Icons.medical_services_rounded;
  }

  // ─── 2. Hero Projection Impact Card ─────────────────────────────────────────

  Widget _buildHeroImpactCard(String symbol, bool isDark) {
    if (_simulationResult == null) return const SizedBox.shrink();

    final res = _simulationResult!;
    final isSurplusPositive = res.monthlyDelta >= 0;
    final deltaColor = isSurplusPositive ? const Color(0xFF10B981) : Colors.redAccent;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
              : [const Color(0xFF1E3A8A), const Color(0xFF0F766E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : Colors.blue.shade900).withOpacity(0.2),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isSurplusPositive ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                      size: 14,
                      color: isSurplusPositive ? Colors.greenAccent : Colors.orangeAccent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isSurplusPositive ? 'Cashflow Boost' : 'Cashflow Drain',
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              Text(
                'Runway: ${res.simulatedRunwayMonths.toStringAsFixed(1)} mo',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Big Monthly Extra / Deficit
          Text(
            'Projected Monthly Change',
            style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12),
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${res.monthlyDelta >= 0 ? '+' : ''}${_formatMoney(res.monthlyDelta, symbol)}',
                style: TextStyle(
                  color: isSurplusPositive ? const Color(0xFF34D399) : const Color(0xFFF87171),
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '/ month',
                style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Metric comparison grid
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMetricCol(
                  label: '1-Year Total',
                  val: '${res.annualizedExtraSavings >= 0 ? '+' : ''}${_formatMoney(res.annualizedExtraSavings, symbol)}',
                  valColor: Colors.white,
                ),
                Container(width: 1, height: 32, color: Colors.white.withOpacity(0.15)),
                _buildMetricCol(
                  label: 'Savings Rate',
                  val: '${res.simulatedSavingsRate.toStringAsFixed(1)}%',
                  valColor: res.simulatedSavingsRate >= res.baselineSavingsRate ? Colors.greenAccent : Colors.orangeAccent,
                  subLabel: 'base ${res.baselineSavingsRate.toStringAsFixed(0)}%',
                ),
                Container(width: 1, height: 32, color: Colors.white.withOpacity(0.15)),
                _buildMetricCol(
                  label: 'Net Surplus',
                  val: _formatMoney(res.simulatedNetMonthly, symbol),
                  valColor: Colors.white,
                  subLabel: 'base ${_formatMoney(res.baselineNetMonthly, symbol)}',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCol({
    required String label,
    required String val,
    required Color valColor,
    String? subLabel,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.65), fontSize: 10, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 2),
        Text(
          val,
          style: TextStyle(color: valColor, fontSize: 13, fontWeight: FontWeight.bold),
        ),
        if (subLabel != null)
          Text(
            subLabel,
            style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 9),
          ),
      ],
    );
  }

  // ─── 3. 12-Month Accumulation Trajectory Visualizer ─────────────────────────

  Widget _buildTrajectoryVisualizer(String symbol, bool isDark) {
    final res = _simulationResult!;
    final baseMonthly = res.baselineNetMonthly;
    final simMonthly = res.simulatedNetMonthly;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '12-Month Cumulative Cashflow',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                Row(
                  children: [
                    _buildLegendDot(Colors.grey.shade400, 'Baseline'),
                    const SizedBox(width: 12),
                    _buildLegendDot(Colors.teal, 'Simulated'),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 120,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (i) {
                  final monthIndex = (i + 1) * 2; // Months 2, 4, 6, 8, 10, 12
                  final baseAccum = baseMonthly * monthIndex;
                  final simAccum = simMonthly * monthIndex;

                  final maxVal = math.max(
                    1.0,
                    math.max(baseMonthly.abs() * 12, simMonthly.abs() * 12),
                  );

                  final baseHeight = ((baseAccum.abs() / maxVal) * 80).clamp(4.0, 80.0);
                  final simHeight = ((simAccum.abs() / maxVal) * 80).clamp(4.0, 80.0);

                  return Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            width: 12,
                            height: baseHeight,
                            decoration: BoxDecoration(
                              color: baseAccum >= 0 ? Colors.grey.shade400 : Colors.red.shade200,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            width: 12,
                            height: simHeight,
                            decoration: BoxDecoration(
                              color: simAccum >= 0 ? Colors.teal : Colors.orangeAccent,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'M$monthIndex',
                        style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
        ),
      ],
    );
  }

  // ─── 4. Active Tab Adjustment Panel ─────────────────────────────────────────

  Widget _buildActiveTabPanel(String symbol, bool isDark) {
    return AnimatedBuilder(
      animation: _tabController,
      builder: (context, _) {
        switch (_tabController.index) {
          case 0:
            return _buildIncomeTab(symbol, isDark);
          case 1:
            return _buildCategoriesTab(symbol, isDark);
          case 2:
            return _buildCommitmentsTab(symbol, isDark);
          case 3:
            return _buildGoalsAndShocksTab(symbol, isDark);
          default:
            return const SizedBox.shrink();
        }
      },
    );
  }

  // ─── Tab 0: Income Adjustments ──────────────────────────────────────────────

  Widget _buildIncomeTab(String symbol, bool isDark) {
    final pct = _currentScenario.incomeDeltaPct;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isDark ? Colors.grey.shade800 : Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Salary / Base Income Delta',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                Text(
                  '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: pct >= 0 ? Colors.green : Colors.red,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Slider(
              value: pct.clamp(-50.0, 50.0),
              min: -50.0,
              max: 50.0,
              divisions: 20,
              label: '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(0)}%',
              onChanged: _updateIncomeDeltaPct,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [-20.0, -10.0, 0.0, 10.0, 25.0].map((quick) {
                final isSelected = (pct - quick).abs() < 0.5;
                return ChoiceChip(
                  label: Text('${quick >= 0 ? '+' : ''}${quick.toStringAsFixed(0)}%'),
                  labelStyle: TextStyle(
                    fontSize: 11,
                    color: isSelected ? Colors.white : null,
                  ),
                  selected: isSelected,
                  onSelected: (_) => _updateIncomeDeltaPct(quick),
                );
              }).toList(),
            ),
            const Divider(height: 32),
            const Text(
              'Additional Fixed Side-Gig / Freelance Income',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _sideIncomeController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                prefixText: '$symbol ',
                hintText: 'e.g. 1,000,000',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                isDense: true,
              ),
              onChanged: (val) {
                final parsed = double.tryParse(val.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0.0;
                setState(() {
                  _activePresetId = null;
                  _currentScenario = _currentScenario.copyWith(incomeFixedDelta: parsed);
                });
                _recalculateSimulation();
              },
            ),
          ],
        ),
      ),
    );
  }

  // ─── Tab 1: Category Trims & Inflation ──────────────────────────────────────

  Widget _buildCategoriesTab(String symbol, bool isDark) {
    if (_simulationResult == null) return const SizedBox.shrink();

    final baselineCats = _simulationResult!.categoryBaselineMap;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isDark ? Colors.grey.shade800 : Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Category Spending Trims (or Inflation)',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Slide right to cut spending, or slide left to simulate inflation.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            ...baselineCats.entries.map((entry) {
              final catId = entry.key;
              final baseVal = entry.value;
              final cutPct = _currentScenario.categoryExpenseCutPcts[catId] ?? 0.0;
              final simVal = _simulationResult!.categorySimulatedMap[catId] ?? baseVal;

              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _getCategoryName(catId),
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        Text(
                          '${cutPct > 0 ? '-' : (cutPct < 0 ? '+' : '')}${cutPct.abs().toStringAsFixed(0)}%  '
                          '(${_formatMoney(simVal, symbol)})',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: cutPct > 0 ? Colors.green : (cutPct < 0 ? Colors.red : Colors.grey),
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: cutPct.clamp(-30.0, 70.0),
                      min: -30.0,
                      max: 70.0,
                      divisions: 20,
                      label: '${cutPct.toStringAsFixed(0)}%',
                      onChanged: (val) => _updateCategoryCut(catId, val),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  String _getCategoryName(String id) {
    switch (id.toLowerCase()) {
      case 'food':
        return 'Food & Dining';
      case 'transport':
        return 'Transportation';
      case 'utilities':
        return 'Bills & Utilities';
      case 'entertainment':
        return 'Entertainment & Fun';
      case 'shopping':
        return 'Shopping & Discretionary';
      case 'health':
        return 'Healthcare & Wellness';
      default:
        return id[0].toUpperCase() + id.substring(1);
    }
  }

  // ─── Tab 2: Recurring Commitments ───────────────────────────────────────────

  Widget _buildCommitmentsTab(String symbol, bool isDark) {
    final commitments = _currentScenario.addedRecurringExpenses;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isDark ? Colors.grey.shade800 : Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Added Recurring Commitments',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  onPressed: () => _showAddCommitmentDialog(symbol),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add'),
                ),
              ],
            ),
            if (commitments.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'No added recurring commitments in this scenario.\nTap "+ Add" to simulate a vehicle loan, rent adjustment, or gym membership.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                  ),
                ),
              )
            else
              ...commitments.map((item) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: Colors.teal.withOpacity(0.12),
                    child: const Icon(Icons.repeat, color: Colors.teal, size: 18),
                  ),
                  title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  subtitle: Text(item.category, style: TextStyle(color: Colors.grey.shade600, fontSize: 11)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '+${_formatMoney(item.amount, symbol)}/mo',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.redAccent),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18, color: Colors.grey),
                        onPressed: () => _removeRecurringCommitment(item.id),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  void _showAddCommitmentDialog(String symbol) {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    String category = 'transport';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Recurring Commitment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Commitment Name',
                hintText: 'e.g. Car Loan or Gym',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Monthly Cost',
                prefixText: '$symbol ',
                hintText: '2,500,000',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: const [
                DropdownMenuItem(value: 'transport', child: Text('Transport / Vehicle')),
                DropdownMenuItem(value: 'utilities', child: Text('Housing / Utilities')),
                DropdownMenuItem(value: 'entertainment', child: Text('Subscription / Fun')),
                DropdownMenuItem(value: 'health', child: Text('Health / Wellness')),
                DropdownMenuItem(value: 'other', child: Text('Other')),
              ],
              onChanged: (val) {
                if (val != null) category = val;
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final title = titleCtrl.text.trim();
              final amount = double.tryParse(amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0.0;
              if (title.isNotEmpty && amount > 0) {
                _addRecurringCommitment(title, amount, category);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  // ─── Tab 3: Goals & Emergency Shocks ─────────────────────────────────────────

  Widget _buildGoalsAndShocksTab(String symbol, bool isDark) {
    final shockVal = _currentScenario.oneTimeShockAmount;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isDark ? Colors.grey.shade800 : Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'One-Time Emergency Cash Shock',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Test how a sudden repair or medical emergency impacts your liquid runway.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _shockAmountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                prefixText: '$symbol ',
                hintText: 'e.g. 5,000,000',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                isDense: true,
              ),
              onChanged: (val) {
                final parsed = double.tryParse(val.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0.0;
                setState(() {
                  _activePresetId = null;
                  _currentScenario = _currentScenario.copyWith(oneTimeShockAmount: parsed);
                });
                _recalculateSimulation();
              },
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [0.0, 2000000.0, 5000000.0, 10000000.0].map((quick) {
                final isSelected = (shockVal - quick).abs() < 1.0;
                final label = quick == 0 ? 'None' : '${symbol}${(quick / 1000000).toStringAsFixed(0)}M';
                return ChoiceChip(
                  label: Text(label),
                  selected: isSelected,
                  onSelected: (_) {
                    _shockAmountController.text = quick == 0 ? '' : quick.toStringAsFixed(0);
                    setState(() {
                      _activePresetId = null;
                      _currentScenario = _currentScenario.copyWith(oneTimeShockAmount: quick);
                    });
                    _recalculateSimulation();
                  },
                );
              }).toList(),
            ),
            const Divider(height: 32),
            const Text(
              'Target Savings Goal Acceleration',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Project how many months earlier you will achieve your target savings goal.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _targetGoalController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                prefixText: '$symbol ',
                hintText: 'e.g. 30,000,000',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                isDense: true,
              ),
              onChanged: (val) {
                final parsed = double.tryParse(val.replaceAll(RegExp(r'[^0-9]'), ''));
                setState(() {
                  _activePresetId = null;
                  _currentScenario = _currentScenario.copyWith(targetGoalAmount: parsed);
                });
                _recalculateSimulation();
              },
            ),
          ],
        ),
      ),
    );
  }

  // ─── 5. Diagnostic AI Observations Card ─────────────────────────────────────

  Widget _buildDiagnosticObservationsCard(bool isDark) {
    final observations = _simulationResult!.keyObservations;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isDark ? Colors.grey.shade800 : Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.auto_awesome, color: Colors.amber, size: 18),
                SizedBox(width: 8),
                Text(
                  'Simulation Takeaways & Diagnostics',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...observations.map((obs) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 5),
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: Colors.teal,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        obs,
                        style: const TextStyle(fontSize: 13, height: 1.4),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  // ─── Save & Saved Scenarios Sheets ──────────────────────────────────────────

  void _showSaveScenarioDialog() {
    final nameCtrl = TextEditingController(text: _currentScenario.name);
    final descCtrl = TextEditingController(text: _currentScenario.description);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save What-If Scenario'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Scenario Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: 'Description (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isNotEmpty) {
                final toSave = _currentScenario.copyWith(
                  id: 'saved_${DateTime.now().millisecondsSinceEpoch}',
                  name: name,
                  description: descCtrl.text.trim(),
                );
                await _simulationService.saveCustomScenario(toSave);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Saved scenario "$name"')),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showSavedScenariosSheet() async {
    final saved = await _simulationService.getCustomScenarios();

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    child: Text(
                      'Saved What-If Scenarios',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (saved.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          'No saved scenarios yet. Customize your simulation parameters and tap "Save Current Scenario Preset" to bookmark.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey, fontSize: 13),
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: saved.length,
                        itemBuilder: (ctx, index) {
                          final item = saved[index];
                          return ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Colors.teal,
                              child: Icon(Icons.bookmark, color: Colors.white, size: 18),
                            ),
                            title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: item.description.isNotEmpty ? Text(item.description) : null,
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline, size: 20),
                              onPressed: () async {
                                await _simulationService.deleteCustomScenario(item.id);
                                setSheetState(() => saved.removeAt(index));
                              },
                            ),
                            onTap: () {
                              Navigator.pop(ctx);
                              _applyPreset(item);
                            },
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
