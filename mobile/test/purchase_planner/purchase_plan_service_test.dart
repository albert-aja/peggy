import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:peggy/data/models/purchase_plan.dart';
import 'package:peggy/data/models/simulation_scenario.dart';
import 'package:peggy/domain/services/purchase_plan_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const userId = 'purchase-test-user';
  var now = DateTime(2026, 10, 29, 10);
  late PurchasePlanService service;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    now = DateTime(2026, 10, 29, 10);
    service = PurchasePlanService(now: () => now, userId: () => userId);
  });

  test(
    'persists plan and cooling-off history across service instances',
    () async {
      final plan = await service.createPlan(
        name: 'Laptop',
        amount: 15000000,
        reserveAmount: 3000000,
        coolingOff: const Duration(days: 3),
      );
      final restored = await PurchasePlanService(
        userId: () => userId,
      ).getPlans();

      expect(restored.single.id, plan.id);
      expect(
        restored.single.activeCoolingOff!.reviewAt,
        DateTime(2026, 11, 1, 10),
      );
      expect(plan.activeCoolingOff!.toJson()['reviewAt'], endsWith('Z'));
      expect(restored.single.isReadyForReview(now), isFalse);
    },
  );

  test(
    'restart cooling period appends history and review expires by clock',
    () async {
      var plan = await service.createPlan(
        name: 'Phone',
        amount: 5000000,
        coolingOff: const Duration(hours: 1),
      );
      now = now.add(const Duration(hours: 1));
      expect(plan.isReadyForReview(now), isTrue);

      plan = await service.updatePlan(
        plan,
        restartCoolingOff: const Duration(days: 1),
      );
      expect(plan.coolingOffHistory, hasLength(2));
      expect(plan.isReadyForReview(now), isFalse);
    },
  );

  test('disabling timer preserves history and removes review prompt', () async {
    var plan = await service.createPlan(
      name: 'Camera',
      amount: 8000000,
      coolingOff: const Duration(hours: 1),
    );
    now = now.add(const Duration(hours: 1));
    expect(plan.isReadyForReview(now), isTrue);

    plan = await service.disableCoolingOff(plan);
    expect(plan.isReadyForReview(now), isFalse);
    expect(plan.coolingOffHistory, hasLength(1));
  });

  test('complete and abandon are plan-only lifecycle changes', () async {
    final plan = await service.createPlan(name: 'Desk', amount: 1200000);
    await service.completePlan(plan);
    final stored = await service.getPlans();
    expect(stored.single.status, PurchasePlanStatus.completed);
    expect(stored.single.amount, 1200000);
  });

  test('round-trips hypothetical scenario snapshot with plan', () async {
    const scenario = SimulationScenario(
      id: 'scenario-1',
      name: 'Lower dining spend',
      categoryExpenseCutPcts: {'food': 20},
    );
    final plan = await service.createPlan(
      name: 'Laptop',
      amount: 15000000,
      scenarioId: scenario.id,
      scenarioSnapshot: scenario,
    );

    final restored = (await service.getPlans()).single;
    expect(restored.scenarioId, scenario.id);
    expect(restored.scenarioSnapshot?.name, scenario.name);
    expect(restored.scenarioSnapshot?.categoryExpenseCutPcts['food'], 20);
    expect(plan.scenarioSnapshot?.id, scenario.id);
  });

  test('rejects invalid price and unsupported cooling duration', () async {
    await expectLater(
      service.createPlan(name: 'Invalid', amount: 0),
      throwsArgumentError,
    );
    await expectLater(
      service.createPlan(
        name: 'Invalid timer',
        amount: 100,
        coolingOff: const Duration(minutes: 30),
      ),
      throwsArgumentError,
    );
  });
}
