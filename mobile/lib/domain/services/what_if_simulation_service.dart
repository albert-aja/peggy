import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/simulation_scenario.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';

/// Service responsible for calculating financial forecasts, runway projections,
/// and "What-If" decision modeling across income, categories, recurring commitments,
/// and unexpected financial shocks.
class WhatIfSimulationService {
  static final WhatIfSimulationService _instance = WhatIfSimulationService._internal();

  final TransactionService _txService;
  final PocketService _pocketService;
  final FlutterSecureStorage _storage;

  static const String _savedScenariosKey = 'what_if_saved_scenarios_v1';

  // Realistic baseline fallback values when transactions are completely empty
  static const double fallbackBaselineIncome = 8500000.0;
  static const double fallbackBaselineExpense = 5200000.0;
  static const Map<String, double> fallbackCategorySpending = {
    'food': 2200000.0,
    'transport': 800000.0,
    'utilities': 950000.0,
    'entertainment': 650000.0,
    'shopping': 600000.0,
  };

  factory WhatIfSimulationService({
    TransactionService? txService,
    PocketService? pocketService,
    FlutterSecureStorage? storage,
  }) {
    if (txService != null || pocketService != null || storage != null) {
      return WhatIfSimulationService._custom(
        txService ?? TransactionService(),
        pocketService ?? PocketService(),
        storage ?? const FlutterSecureStorage(),
      );
    }
    return _instance;
  }

  WhatIfSimulationService._internal()
      : _txService = TransactionService(),
        _pocketService = PocketService(),
        _storage = const FlutterSecureStorage();

  WhatIfSimulationService._custom(this._txService, this._pocketService, this._storage);

  /// Quick-tap preset scenarios reflecting common financial decisions and life events.
  static final List<SimulationScenario> predefinedPresets = [
    const SimulationScenario(
      id: 'preset_discretionary_cut',
      name: 'Trim Discretionary (-20%)',
      description: 'Cut dining out, entertainment, and shopping expenses by 20% to accelerate cashflow.',
      categoryExpenseCutPcts: {
        'food': 20.0,
        'entertainment': 25.0,
        'shopping': 20.0,
      },
    ),
    const SimulationScenario(
      id: 'preset_side_hustle',
      name: 'Side Hustle Boost (+15%)',
      description: 'Simulate a 15% salary bump plus Rp 1,000,000/mo freelance income.',
      incomeDeltaPct: 15.0,
      incomeFixedDelta: 1000000.0,
    ),
    const SimulationScenario(
      id: 'preset_vehicle_loan',
      name: 'New Vehicle Loan',
      description: 'Test taking on an installment commitment of Rp 2,500,000/month.',
      addedRecurringExpenses: [
        SimulationRecurringExpense(
          id: 'preset_car_1',
          title: 'Car Loan Installment',
          amount: 2500000.0,
          category: 'transport',
        ),
      ],
    ),
    const SimulationScenario(
      id: 'preset_inflation',
      name: 'Inflation Squeeze (+10%)',
      description: 'Models a 10% rise across utilities, groceries, and transport essentials.',
      categoryExpenseCutPcts: {
        'food': -10.0,
        'utilities': -10.0,
        'transport': -10.0,
      },
    ),
    const SimulationScenario(
      id: 'preset_emergency_shock',
      name: 'Emergency Shock',
      description: 'Evaluate runway survival against a sudden Rp 5,000,000 emergency expense.',
      oneTimeShockAmount: 5000000.0,
    ),
  ];

  List<SimulationScenario> getPresetScenarios() => List.unmodifiable(predefinedPresets);

  /// Compute baseline monthly income from recent transactions or fallback.
  double getBaselineIncome(DateTime month) {
    final txIncome = _txService.getTotalIncome(month);
    if (txIncome > 0) return txIncome;

    // Check previous month if current month is brand new
    final prevMonth = DateTime(month.year, month.month - 1);
    final prevTxIncome = _txService.getTotalIncome(prevMonth);
    if (prevTxIncome > 0) return prevTxIncome;

    return fallbackBaselineIncome;
  }

  /// Compute baseline monthly expense from recent transactions or fallback.
  double getBaselineExpense(DateTime month) {
    final txExpense = _txService.getTotalExpense(month);
    if (txExpense > 0) return txExpense;

    final prevMonth = DateTime(month.year, month.month - 1);
    final prevTxExpense = _txService.getTotalExpense(prevMonth);
    if (prevTxExpense > 0) return prevTxExpense;

    return fallbackBaselineExpense;
  }

  /// Compute baseline category breakdown.
  Map<String, double> getBaselineCategories(DateTime month) {
    final spending = _txService.getSpendingByCategory(month);
    if (spending.isNotEmpty) return Map.from(spending);

    final prevMonth = DateTime(month.year, month.month - 1);
    final prevSpending = _txService.getSpendingByCategory(prevMonth);
    if (prevSpending.isNotEmpty) return Map.from(prevSpending);

    return Map.from(fallbackCategorySpending);
  }

  /// Retrieve current total liquid balances across all pockets.
  Future<double> getCurrentLiquidSavings() async {
    try {
      final pockets = _pocketService.getAll();
      if (pockets.isNotEmpty) {
        final total = pockets.fold(0.0, (sum, p) => sum + p.balance);
        if (total > 0) return total;
      }
    } catch (_) {}
    return 10350000.0; // Default starter baseline if pockets uninitialized
  }

  /// Execute simulation math comparing baseline against the hypothetical scenario.
  Future<SimulationResult> runSimulation({
    required SimulationScenario scenario,
    DateTime? targetMonth,
  }) async {
    final month = targetMonth ?? DateTime.now();

    final baselineIncome = getBaselineIncome(month);
    final baselineExpense = getBaselineExpense(month);
    final baselineCategories = getBaselineCategories(month);
    final currentSavings = await getCurrentLiquidSavings();

    // 1. Calculate Simulated Income
    final simulatedIncome = math.max(
      0.0,
      (baselineIncome * (1.0 + (scenario.incomeDeltaPct / 100.0))) + scenario.incomeFixedDelta,
    );

    // 2. Calculate Simulated Category Spending
    final Map<String, double> simulatedCategories = {};
    double totalSimulatedCatExpense = 0.0;
    double totalBaselineCatExpense = 0.0;

    for (final entry in baselineCategories.entries) {
      final catId = entry.key;
      final baselineVal = entry.value;
      totalBaselineCatExpense += baselineVal;

      final cutPct = scenario.categoryExpenseCutPcts[catId] ?? 0.0;
      // Note: cutPct > 0 means spending is reduced. cutPct < 0 means inflation/spending increase.
      final simulatedVal = math.max(0.0, baselineVal * (1.0 - (cutPct / 100.0)));
      simulatedCategories[catId] = simulatedVal;
      totalSimulatedCatExpense += simulatedVal;
    }

    // Uncategorized difference preserves other expenses not in the category map
    final uncategorizedBaseline = math.max(0.0, baselineExpense - totalBaselineCatExpense);

    // 3. Added Recurring Expenses
    final recurringTotal = scenario.addedRecurringExpenses.fold(
      0.0,
      (sum, item) => sum + item.amount,
    );

    final simulatedExpense = math.max(
      0.0,
      totalSimulatedCatExpense + uncategorizedBaseline + recurringTotal,
    );

    // 4. Net Monthly Cashflows & Savings Rates
    final baselineNet = baselineIncome - baselineExpense;
    final simulatedNet = simulatedIncome - simulatedExpense;
    final monthlyDelta = simulatedNet - baselineNet;

    final baselineSavingsRate = baselineIncome > 0
        ? ((baselineNet / baselineIncome) * 100.0).clamp(-100.0, 100.0)
        : 0.0;
    final simulatedSavingsRate = simulatedIncome > 0
        ? ((simulatedNet / simulatedIncome) * 100.0).clamp(-100.0, 100.0)
        : 0.0;

    // 5. Multi-year cumulative extra accumulation
    final annualizedExtra = monthlyDelta * 12.0;
    final threeYearExtra = monthlyDelta * 36.0;

    // 6. Liquid Emergency Runway (in Months)
    final baselineRunway = baselineExpense > 0
        ? (currentSavings / baselineExpense)
        : 99.0;

    final postShockSavings = math.max(0.0, currentSavings - scenario.oneTimeShockAmount);
    final simulatedRunway = simulatedExpense > 0
        ? (postShockSavings / simulatedExpense)
        : 99.0;

    // 7. Savings Goal Projection (if requested)
    int? baselineMonthsToGoal;
    int? simulatedMonthsToGoal;
    int? monthsSavedToGoal;

    if (scenario.targetGoalAmount != null && scenario.targetGoalAmount! > 0) {
      final target = scenario.targetGoalAmount!;
      final baseRemaining = math.max(0.0, target - currentSavings);
      final simRemaining = math.max(0.0, target - postShockSavings);

      if (baselineNet > 0) {
        baselineMonthsToGoal = (baseRemaining / baselineNet).ceil();
      }
      if (simulatedNet > 0) {
        simulatedMonthsToGoal = (simRemaining / simulatedNet).ceil();
      }

      if (baselineMonthsToGoal != null && simulatedMonthsToGoal != null) {
        monthsSavedToGoal = baselineMonthsToGoal - simulatedMonthsToGoal;
      }
    }

    // 8. Generate Key Observations
    final observations = _generateObservations(
      baselineNet: baselineNet,
      simulatedNet: simulatedNet,
      monthlyDelta: monthlyDelta,
      annualizedExtra: annualizedExtra,
      baselineRunway: baselineRunway,
      simulatedRunway: simulatedRunway,
      oneTimeShock: scenario.oneTimeShockAmount,
      monthsSavedToGoal: monthsSavedToGoal,
      recurringTotal: recurringTotal,
      targetGoalAmount: scenario.targetGoalAmount,
    );

    return SimulationResult(
      baselineMonthlyIncome: baselineIncome,
      baselineMonthlyExpense: baselineExpense,
      baselineNetMonthly: baselineNet,
      baselineSavingsRate: baselineSavingsRate,
      simulatedMonthlyIncome: simulatedIncome,
      simulatedMonthlyExpense: simulatedExpense,
      simulatedNetMonthly: simulatedNet,
      simulatedSavingsRate: simulatedSavingsRate,
      monthlyDelta: monthlyDelta,
      annualizedExtraSavings: annualizedExtra,
      threeYearExtraSavings: threeYearExtra,
      currentLiquidSavings: currentSavings,
      baselineRunwayMonths: baselineRunway,
      simulatedRunwayMonths: simulatedRunway,
      baselineMonthsToGoal: baselineMonthsToGoal,
      simulatedMonthsToGoal: simulatedMonthsToGoal,
      monthsSavedToGoal: monthsSavedToGoal,
      categoryBaselineMap: baselineCategories,
      categorySimulatedMap: simulatedCategories,
      keyObservations: observations,
    );
  }

  List<String> _generateObservations({
    required double baselineNet,
    required double simulatedNet,
    required double monthlyDelta,
    required double annualizedExtra,
    required double baselineRunway,
    required double simulatedRunway,
    required double oneTimeShock,
    required int? monthsSavedToGoal,
    required double recurringTotal,
    required double? targetGoalAmount,
  }) {
    final List<String> obs = [];

    if (monthlyDelta > 0) {
      obs.add(
        'Produces an extra +${_formatCurrency(monthlyDelta)} monthly surplus, yielding +${_formatCurrency(annualizedExtra)} across 1 year.',
      );
    } else if (monthlyDelta < 0) {
      obs.add(
        'Reduces monthly free cashflow by -${_formatCurrency(monthlyDelta.abs())}, requiring attention to balance burn rate.',
      );
    } else {
      obs.add('Cashflow remains neutral compared to your current baseline.');
    }

    if (recurringTotal > 0) {
      obs.add(
        'New recurring commitments add ${_formatCurrency(recurringTotal)} to fixed monthly outflow.',
      );
    }

    if (oneTimeShock > 0) {
      obs.add(
        'Absorbing the ${_formatCurrency(oneTimeShock)} emergency shock shifts liquid runway from ${baselineRunway.toStringAsFixed(1)} to ${simulatedRunway.toStringAsFixed(1)} months.',
      );
    } else if ((simulatedRunway - baselineRunway).abs() >= 0.1) {
      final delta = simulatedRunway - baselineRunway;
      final sign = delta >= 0 ? '+' : '';
      obs.add(
        'Emergency fund runway changes by $sign${delta.toStringAsFixed(1)} months (now ${simulatedRunway.toStringAsFixed(1)} months).',
      );
    }

    if (monthsSavedToGoal != null) {
      if (monthsSavedToGoal > 0) {
        obs.add(
          'Reaches your target savings goal $monthsSavedToGoal month(s) faster than your current trajectory!',
        );
      } else if (monthsSavedToGoal < 0) {
        obs.add(
          'Delays your target savings goal by ${monthsSavedToGoal.abs()} month(s).',
        );
      }
    }

    return obs;
  }

  String _formatCurrency(double amount) {
    if (amount >= 1000000) {
      return 'Rp ${(amount / 1000000).toStringAsFixed(1)}M';
    } else if (amount >= 1000) {
      return 'Rp ${(amount / 1000).toStringAsFixed(0)}k';
    }
    return 'Rp ${amount.toStringAsFixed(0)}';
  }

  // ============ CUSTOM SCENARIO PERSISTENCE ============

  Future<List<SimulationScenario>> getCustomScenarios() async {
    try {
      final raw = await _storage.read(key: _savedScenariosKey);
      if (raw != null && raw.isNotEmpty) {
        final list = jsonDecode(raw) as List<dynamic>;
        return list
            .map((e) => SimulationScenario.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> saveCustomScenario(SimulationScenario scenario) async {
    final existing = await getCustomScenarios();
    final updated = existing.where((s) => s.id != scenario.id).toList()..add(scenario);
    await _storage.write(
      key: _savedScenariosKey,
      value: jsonEncode(updated.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> deleteCustomScenario(String scenarioId) async {
    final existing = await getCustomScenarios();
    final updated = existing.where((s) => s.id != scenarioId).toList();
    await _storage.write(
      key: _savedScenariosKey,
      value: jsonEncode(updated.map((e) => e.toJson()).toList()),
    );
  }
}
