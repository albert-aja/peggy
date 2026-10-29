import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:peggy/data/models/purchase_plan.dart';
import 'package:peggy/data/models/simulation_scenario.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class PurchasePlanService {
  static const _storageKey = 'future_purchase_plans_v1';

  final FlutterSecureStorage _storage;
  final DateTime Function() _now;
  final String? Function()? _userId;

  PurchasePlanService({
    FlutterSecureStorage? storage,
    DateTime Function()? now,
    String? Function()? userId,
  }) : _storage = storage ?? const FlutterSecureStorage(),
       _now = now ?? DateTime.now,
       _userId = userId;

  String get _scopedKey {
    String? userId;
    if (_userId != null) {
      userId = _userId();
    } else {
      try {
        userId = Supabase.instance.client.auth.currentSession?.user.id;
      } catch (_) {}
    }
    return userId == null || userId.isEmpty
        ? _storageKey
        : '${_storageKey}_$userId';
  }

  Future<List<PurchasePlan>> getPlans() async {
    try {
      final raw = await _storage.read(key: _scopedKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(PurchasePlan.fromJson)
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    } catch (_) {
      return [];
    }
  }

  Future<PurchasePlan> createPlan({
    required String name,
    required double amount,
    String? productUrl,
    DateTime? targetDate,
    String? fundingPocketId,
    double reserveAmount = 0,
    String? notes,
    Duration? coolingOff,
    String? scenarioId,
    SimulationScenario? scenarioSnapshot,
  }) async {
    _validate(name, amount, reserveAmount);
    _validateCoolingOff(coolingOff);
    final now = _now();
    final history = coolingOff == null
        ? <CoolingOffPeriod>[]
        : [
            CoolingOffPeriod(
              startedAt: now,
              reviewAt: now.add(coolingOff),
              durationMinutes: coolingOff.inMinutes,
            ),
          ];
    final plan = PurchasePlan(
      id: const Uuid().v4(),
      name: name.trim(),
      amount: amount,
      productUrl: productUrl?.trim().isEmpty == true
          ? null
          : productUrl?.trim(),
      targetDate: targetDate,
      fundingPocketId: fundingPocketId,
      reserveAmount: reserveAmount,
      notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
      coolingOffEnabled: coolingOff != null,
      coolingOffHistory: history,
      scenarioId: scenarioId,
      scenarioSnapshot: scenarioSnapshot,
      createdAt: now,
      updatedAt: now,
    );
    await _save([...await getPlans(), plan]);
    return plan;
  }

  Future<PurchasePlan> updatePlan(
    PurchasePlan plan, {
    Duration? restartCoolingOff,
  }) async {
    _validate(plan.name, plan.amount, plan.reserveAmount);
    _validateCoolingOff(restartCoolingOff);
    var history = plan.coolingOffHistory;
    if (restartCoolingOff != null) {
      final now = _now();
      history = [
        ...history,
        CoolingOffPeriod(
          startedAt: now,
          reviewAt: now.add(restartCoolingOff),
          durationMinutes: restartCoolingOff.inMinutes,
        ),
      ];
    }
    final updated = plan.copyWith(
      coolingOffEnabled: restartCoolingOff == null
          ? plan.coolingOffEnabled
          : true,
      coolingOffHistory: history,
      updatedAt: _now(),
    );
    final plans = await getPlans();
    final index = plans.indexWhere((item) => item.id == plan.id);
    if (index < 0) throw StateError('Purchase plan not found');
    plans[index] = updated;
    await _save(plans);
    return updated;
  }

  Future<PurchasePlan> postponePlan(
    PurchasePlan plan, {
    DateTime? targetDate,
    Duration? restartCoolingOff,
  }) => updatePlan(
    plan.copyWith(targetDate: targetDate, clearTargetDate: targetDate == null),
    restartCoolingOff: restartCoolingOff,
  );

  Future<PurchasePlan> completePlan(PurchasePlan plan) =>
      updatePlan(plan.copyWith(status: PurchasePlanStatus.completed));

  Future<PurchasePlan> disableCoolingOff(PurchasePlan plan) =>
      updatePlan(plan.copyWith(coolingOffEnabled: false));

  Future<PurchasePlan> abandonPlan(PurchasePlan plan) =>
      updatePlan(plan.copyWith(status: PurchasePlanStatus.abandoned));

  Future<void> deletePlan(String id) async {
    final plans = await getPlans()
      ..removeWhere((plan) => plan.id == id);
    await _save(plans);
  }

  Future<void> _save(List<PurchasePlan> plans) => _storage.write(
    key: _scopedKey,
    value: jsonEncode(plans.map((plan) => plan.toJson()).toList()),
  );

  void _validate(String name, double amount, double reserve) {
    if (name.trim().isEmpty) throw ArgumentError('Purchase name is required');
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError.value(amount, 'amount', 'Must be greater than zero');
    }
    if (!reserve.isFinite || reserve < 0) {
      throw ArgumentError.value(reserve, 'reserveAmount', 'Cannot be negative');
    }
  }

  void _validateCoolingOff(Duration? duration) {
    if (duration != null &&
        !const [60, 1440, 4320, 10080].contains(duration.inMinutes)) {
      throw ArgumentError.value(
        duration,
        'coolingOff',
        'Unsupported wait duration',
      );
    }
  }
}
