import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:peggy/data/models/simulation_scenario.dart';
import 'package:peggy/domain/services/what_if_simulation_service.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(
      envString:
          'API_BASE_URL=http://localhost:8080\nSUPABASE_URL=http://localhost:54321\nSUPABASE_ANON_KEY=mock-key',
    );
  });

  group('SimulationScenario and Result Models', () {
    test('SimulationRecurringExpense serialization', () {
      const exp = SimulationRecurringExpense(
        id: 'rec_1',
        title: 'Gym Membership',
        amount: 350000.0,
        category: 'health',
      );

      final json = exp.toJson();
      final fromJson = SimulationRecurringExpense.fromJson(json);

      expect(fromJson.id, 'rec_1');
      expect(fromJson.title, 'Gym Membership');
      expect(fromJson.amount, 350000.0);
      expect(fromJson.category, 'health');
    });

    test('SimulationScenario serialization and copyWith', () {
      const scenario = SimulationScenario(
        id: 'test_1',
        name: 'Test Scenario',
        description: 'Test description',
        incomeDeltaPct: 10.0,
        incomeFixedDelta: 500000.0,
        categoryExpenseCutPcts: {'food': 15.0, 'shopping': 20.0},
        oneTimeShockAmount: 2000000.0,
        targetGoalAmount: 50000000.0,
      );

      final json = scenario.toJson();
      final restored = SimulationScenario.fromJson(json);

      expect(restored.id, 'test_1');
      expect(restored.name, 'Test Scenario');
      expect(restored.incomeDeltaPct, 10.0);
      expect(restored.incomeFixedDelta, 500000.0);
      expect(restored.categoryExpenseCutPcts['food'], 15.0);
      expect(restored.oneTimeShockAmount, 2000000.0);
      expect(restored.targetGoalAmount, 50000000.0);

      final modified = scenario.copyWith(name: 'Updated Name', incomeDeltaPct: 20.0);
      expect(modified.name, 'Updated Name');
      expect(modified.incomeDeltaPct, 20.0);
      expect(modified.incomeFixedDelta, 500000.0); // Preserved
    });
  });

  group('WhatIfSimulationService - Math & Projections', () {
    late WhatIfSimulationService service;

    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
      service = WhatIfSimulationService();
    });

    test('getPresetScenarios returns predefined templates', () {
      final presets = service.getPresetScenarios();
      expect(presets.length, greaterThanOrEqualTo(5));

      final names = presets.map((p) => p.name).toList();
      expect(names.any((n) => n.contains('Discretionary')), isTrue);
      expect(names.any((n) => n.contains('Side Hustle')), isTrue);
      expect(names.any((n) => n.contains('Vehicle Loan')), isTrue);
      expect(names.any((n) => n.contains('Inflation')), isTrue);
      expect(names.any((n) => n.contains('Emergency Shock')), isTrue);
    });

    test('runSimulation with category expense cuts increases monthly surplus', () async {
      const scenario = SimulationScenario(
        id: 'cut_test',
        name: 'Category Cut Test',
        categoryExpenseCutPcts: {
          'food': 20.0, // 20% cut of 2,200,000 = 440,000 savings
          'entertainment': 50.0, // 50% cut of 650,000 = 325,000 savings
        },
      );

      final result = await service.runSimulation(scenario: scenario);

      expect(result.simulatedMonthlyExpense, lessThan(result.baselineMonthlyExpense));
      expect(result.monthlyDelta, greaterThan(0));
      expect(result.annualizedExtraSavings, result.monthlyDelta * 12);
      expect(result.simulatedRunwayMonths, greaterThan(result.baselineRunwayMonths));
      expect(result.keyObservations, isNotEmpty);
    });

    test('runSimulation with income boost increases savings rate', () async {
      const scenario = SimulationScenario(
        id: 'income_boost',
        name: 'Income Boost',
        incomeDeltaPct: 20.0, // +20%
        incomeFixedDelta: 1000000.0, // +1,000,000 fixed
      );

      final result = await service.runSimulation(scenario: scenario);

      expect(result.simulatedMonthlyIncome, greaterThan(result.baselineMonthlyIncome));
      expect(result.simulatedSavingsRate, greaterThan(result.baselineSavingsRate));
      expect(result.monthlyDelta, greaterThan(0));
    });

    test('runSimulation with recurring loan reduces monthly cashflow', () async {
      const scenario = SimulationScenario(
        id: 'loan_test',
        name: 'Loan Commitment',
        addedRecurringExpenses: [
          SimulationRecurringExpense(
            id: 'car_loan',
            title: 'Car Loan',
            amount: 2000000.0,
            category: 'transport',
          ),
        ],
      );

      final result = await service.runSimulation(scenario: scenario);

      expect(result.simulatedMonthlyExpense, greaterThan(result.baselineMonthlyExpense));
      expect(result.monthlyDelta, lessThan(0));
      expect(result.simulatedRunwayMonths, lessThan(result.baselineRunwayMonths));
      expect(
        result.keyObservations.any((o) => o.contains('Reduces monthly free cashflow')),
        isTrue,
      );
    });

    test('runSimulation with emergency shock reduces simulated runway', () async {
      const scenario = SimulationScenario(
        id: 'shock_test',
        name: 'Emergency Shock',
        oneTimeShockAmount: 5000000.0,
      );

      final result = await service.runSimulation(scenario: scenario);

      expect(result.simulatedRunwayMonths, lessThan(result.baselineRunwayMonths));
      expect(
        result.keyObservations.any((o) => o.contains('emergency shock')),
        isTrue,
      );
    });

    test('runSimulation with target goal calculates timeline acceleration', () async {
      const scenario = SimulationScenario(
        id: 'goal_test',
        name: 'Goal Acceleration',
        incomeFixedDelta: 1500000.0,
        targetGoalAmount: 30000000.0,
      );

      final result = await service.runSimulation(scenario: scenario);

      expect(result.baselineMonthsToGoal, isNotNull);
      expect(result.simulatedMonthsToGoal, isNotNull);
      expect(result.monthsSavedToGoal, isNotNull);
      expect(result.monthsSavedToGoal!, greaterThanOrEqualTo(0));
    });

    test('custom scenarios save, list, and delete successfully', () async {
      const scenarioA = SimulationScenario(
        id: 'custom_a',
        name: 'My Custom Plan A',
        incomeDeltaPct: 5.0,
      );
      const scenarioB = SimulationScenario(
        id: 'custom_b',
        name: 'My Custom Plan B',
        incomeDeltaPct: 10.0,
      );

      await service.saveCustomScenario(scenarioA);
      await service.saveCustomScenario(scenarioB);

      var list = await service.getCustomScenarios();
      expect(list.length, 2);
      expect(list.any((s) => s.id == 'custom_a'), isTrue);
      expect(list.any((s) => s.id == 'custom_b'), isTrue);

      await service.deleteCustomScenario('custom_a');
      list = await service.getCustomScenarios();
      expect(list.length, 1);
      expect(list.first.id, 'custom_b');
    });
  });
}
