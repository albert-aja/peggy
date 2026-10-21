import 'dart:convert';

/// Represents an additional recurring expense item in a what-if simulation
/// (e.g. gym subscription, installment, rent delta).
class SimulationRecurringExpense {
  final String id;
  final String title;
  final double amount;
  final String category;

  const SimulationRecurringExpense({
    required this.id,
    required this.title,
    required this.amount,
    this.category = 'other',
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'amount': amount,
    'category': category,
  };

  factory SimulationRecurringExpense.fromJson(Map<String, dynamic> json) =>
      SimulationRecurringExpense(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        category: json['category'] as String? ?? 'other',
      );
}

/// Represents the parameters of a What-If financial simulation scenario.
class SimulationScenario {
  final String id;
  final String name;
  final String description;
  final double incomeDeltaPct; // percentage delta e.g. +10.0 or -20.0
  final double incomeFixedDelta; // fixed monetary delta e.g. +1,000,000
  final Map<String, double> categoryExpenseCutPcts; // category ID -> cut percentage (0..100)
  final List<SimulationRecurringExpense> addedRecurringExpenses;
  final double oneTimeShockAmount; // one-time unexpected expense
  final double? targetGoalAmount; // optional target savings milestone

  const SimulationScenario({
    required this.id,
    required this.name,
    this.description = '',
    this.incomeDeltaPct = 0.0,
    this.incomeFixedDelta = 0.0,
    this.categoryExpenseCutPcts = const {},
    this.addedRecurringExpenses = const [],
    this.oneTimeShockAmount = 0.0,
    this.targetGoalAmount,
  });

  SimulationScenario copyWith({
    String? id,
    String? name,
    String? description,
    double? incomeDeltaPct,
    double? incomeFixedDelta,
    Map<String, double>? categoryExpenseCutPcts,
    List<SimulationRecurringExpense>? addedRecurringExpenses,
    double? oneTimeShockAmount,
    double? targetGoalAmount,
  }) {
    return SimulationScenario(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      incomeDeltaPct: incomeDeltaPct ?? this.incomeDeltaPct,
      incomeFixedDelta: incomeFixedDelta ?? this.incomeFixedDelta,
      categoryExpenseCutPcts: categoryExpenseCutPcts ?? Map.from(this.categoryExpenseCutPcts),
      addedRecurringExpenses: addedRecurringExpenses ?? List.from(this.addedRecurringExpenses),
      oneTimeShockAmount: oneTimeShockAmount ?? this.oneTimeShockAmount,
      targetGoalAmount: targetGoalAmount ?? this.targetGoalAmount,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'incomeDeltaPct': incomeDeltaPct,
    'incomeFixedDelta': incomeFixedDelta,
    'categoryExpenseCutPcts': categoryExpenseCutPcts,
    'addedRecurringExpenses': addedRecurringExpenses.map((e) => e.toJson()).toList(),
    'oneTimeShockAmount': oneTimeShockAmount,
    'targetGoalAmount': targetGoalAmount,
  };

  factory SimulationScenario.fromJson(Map<String, dynamic> json) => SimulationScenario(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    description: json['description'] as String? ?? '',
    incomeDeltaPct: (json['incomeDeltaPct'] as num?)?.toDouble() ?? 0.0,
    incomeFixedDelta: (json['incomeFixedDelta'] as num?)?.toDouble() ?? 0.0,
    categoryExpenseCutPcts: (json['categoryExpenseCutPcts'] as Map<String, dynamic>?)?.map(
      (k, v) => MapEntry(k, (v as num).toDouble()),
    ) ?? {},
    addedRecurringExpenses: (json['addedRecurringExpenses'] as List<dynamic>?)
        ?.map((e) => SimulationRecurringExpense.fromJson(e as Map<String, dynamic>))
        .toList() ?? [],
    oneTimeShockAmount: (json['oneTimeShockAmount'] as num?)?.toDouble() ?? 0.0,
    targetGoalAmount: (json['targetGoalAmount'] as num?)?.toDouble(),
  );
}

/// The computed result of a What-If scenario against the baseline financial model.
class SimulationResult {
  final double baselineMonthlyIncome;
  final double baselineMonthlyExpense;
  final double baselineNetMonthly;
  final double baselineSavingsRate; // percentage (e.g. 25.0)

  final double simulatedMonthlyIncome;
  final double simulatedMonthlyExpense;
  final double simulatedNetMonthly;
  final double simulatedSavingsRate;

  final double monthlyDelta; // simulatedNetMonthly - baselineNetMonthly
  final double annualizedExtraSavings; // monthlyDelta * 12
  final double threeYearExtraSavings; // monthlyDelta * 36

  final double currentLiquidSavings;
  final double baselineRunwayMonths;
  final double simulatedRunwayMonths;

  final int? baselineMonthsToGoal;
  final int? simulatedMonthsToGoal;
  final int? monthsSavedToGoal;

  final Map<String, double> categoryBaselineMap;
  final Map<String, double> categorySimulatedMap;
  final List<String> keyObservations;

  const SimulationResult({
    required this.baselineMonthlyIncome,
    required this.baselineMonthlyExpense,
    required this.baselineNetMonthly,
    required this.baselineSavingsRate,
    required this.simulatedMonthlyIncome,
    required this.simulatedMonthlyExpense,
    required this.simulatedNetMonthly,
    required this.simulatedSavingsRate,
    required this.monthlyDelta,
    required this.annualizedExtraSavings,
    required this.threeYearExtraSavings,
    required this.currentLiquidSavings,
    required this.baselineRunwayMonths,
    required this.simulatedRunwayMonths,
    this.baselineMonthsToGoal,
    this.simulatedMonthsToGoal,
    this.monthsSavedToGoal,
    required this.categoryBaselineMap,
    required this.categorySimulatedMap,
    required this.keyObservations,
  });
}
