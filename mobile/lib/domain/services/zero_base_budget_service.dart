import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/data/models/zero_base_budget_plan.dart';
import 'package:peggy/data/models/recurring_transaction.dart';
import 'package:peggy/domain/services/category_budget_service.dart';
import 'package:peggy/domain/services/goal_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/scheduler_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';

/// Predefined strategic budgeting split presets
enum ZeroBaseRatioPreset {
  /// 50% Needs (Fixed Bills), 30% Wants (Living/Discretionary), 20% Goals/Savings
  rule50_30_20,

  /// 70% Living & Fixed, 20% Goals/Savings, 10% Discretionary
  rule70_20_10,

  /// 80% Living & Fixed, 20% Savings ("Pay Yourself First")
  rule80_20,
}

extension ZeroBaseRatioPresetExtension on ZeroBaseRatioPreset {
  String get label {
    switch (this) {
      case ZeroBaseRatioPreset.rule50_30_20:
        return '50 / 30 / 20 (Balanced)';
      case ZeroBaseRatioPreset.rule70_20_10:
        return '70 / 20 / 10 (Living Heavy)';
      case ZeroBaseRatioPreset.rule80_20:
        return '80 / 20 (Pay Yourself First)';
    }
  }

  String get description {
    switch (this) {
      case ZeroBaseRatioPreset.rule50_30_20:
        return '50% Fixed Needs • 30% Variable Wants • 20% Goals & Savings';
      case ZeroBaseRatioPreset.rule70_20_10:
        return '70% Fixed & Living • 20% Savings • 10% Discretionary';
      case ZeroBaseRatioPreset.rule80_20:
        return '80% Living Expenses • 20% Dedicated Savings Envelope';
    }
  }

  double get fixedRatio {
    switch (this) {
      case ZeroBaseRatioPreset.rule50_30_20:
        return 0.50;
      case ZeroBaseRatioPreset.rule70_20_10:
        return 0.45;
      case ZeroBaseRatioPreset.rule80_20:
        return 0.50;
    }
  }

  double get categoryRatio {
    switch (this) {
      case ZeroBaseRatioPreset.rule50_30_20:
        return 0.30;
      case ZeroBaseRatioPreset.rule70_20_10:
        return 0.35;
      case ZeroBaseRatioPreset.rule80_20:
        return 0.30;
    }
  }

  double get goalRatio {
    switch (this) {
      case ZeroBaseRatioPreset.rule50_30_20:
        return 0.20;
      case ZeroBaseRatioPreset.rule70_20_10:
        return 0.20;
      case ZeroBaseRatioPreset.rule80_20:
        return 0.20;
    }
  }
}

/// Domain service managing Zero-Base Budgeting ("Envelope Sweep") plans,
/// zero-sum envelope calculus, automated residual sweeps, and plan persistence.
class ZeroBaseBudgetService {
  static final ZeroBaseBudgetService _instance = ZeroBaseBudgetService._internal();

  static const _storagePrefix = 'zero_base_budget_plan_v1_';
  static const _indexStorageKey = 'zero_base_budget_index_v1';

  final FlutterSecureStorage _storage;
  final CategoryBudgetService _categoryBudgetService;
  final GoalService _goalService;
  final PocketService _pocketService;
  final SchedulerService _schedulerService;
  final TransactionService _txService;

  factory ZeroBaseBudgetService({
    FlutterSecureStorage? storage,
    CategoryBudgetService? categoryBudgetService,
    GoalService? goalService,
    PocketService? pocketService,
    SchedulerService? schedulerService,
    TransactionService? txService,
  }) {
    if (storage != null ||
        categoryBudgetService != null ||
        goalService != null ||
        pocketService != null ||
        schedulerService != null ||
        txService != null) {
      return ZeroBaseBudgetService._custom(
        storage ?? const FlutterSecureStorage(),
        categoryBudgetService ?? CategoryBudgetService(),
        goalService ?? GoalService(),
        pocketService ?? PocketService(),
        schedulerService ?? SchedulerService(),
        txService ?? TransactionService(),
      );
    }
    return _instance;
  }

  ZeroBaseBudgetService._internal()
      : _storage = const FlutterSecureStorage(),
        _categoryBudgetService = CategoryBudgetService(),
        _goalService = GoalService(),
        _pocketService = PocketService(),
        _schedulerService = SchedulerService(),
        _txService = TransactionService();

  ZeroBaseBudgetService._custom(
    this._storage,
    this._categoryBudgetService,
    this._goalService,
    this._pocketService,
    this._schedulerService,
    this._txService,
  );

  /// Load a saved zero-base budget plan for a specific month (e.g. '2026-10')
  Future<ZeroBaseBudgetPlan?> loadPlan(String monthKey) async {
    try {
      final jsonStr = await _storage.read(key: '$_storagePrefix$monthKey');
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final map = jsonDecode(jsonStr) as Map<String, dynamic>;
        return ZeroBaseBudgetPlan.fromJson(map);
      }
    } catch (_) {
      // Storage fallback
    }
    return null;
  }

  /// Save or update a zero-base budget plan
  Future<void> savePlan(ZeroBaseBudgetPlan plan) async {
    final jsonStr = jsonEncode(plan.toJson());
    await _storage.write(key: '$_storagePrefix${plan.monthKey}', value: jsonStr);
    await _updateIndex(plan.monthKey);
  }

  /// Delete a saved plan for a month
  Future<void> deletePlan(String monthKey) async {
    await _storage.delete(key: '$_storagePrefix$monthKey');
    await _removeFromIndex(monthKey);
  }

  /// List all saved plan month keys (e.g. ['2026-10', '2026-09'])
  Future<List<String>> getSavedPlanMonths() async {
    try {
      final indexStr = await _storage.read(key: _indexStorageKey);
      if (indexStr != null && indexStr.isNotEmpty) {
        final list = (jsonDecode(indexStr) as List<dynamic>).cast<String>();
        list.sort((a, b) => b.compareTo(a));
        return list;
      }
    } catch (_) {}
    return [];
  }

  Future<void> _updateIndex(String monthKey) async {
    try {
      final months = (await getSavedPlanMonths()).toSet();
      months.add(monthKey);
      final list = months.toList()..sort((a, b) => b.compareTo(a));
      await _storage.write(key: _indexStorageKey, value: jsonEncode(list));
    } catch (_) {}
  }

  Future<void> _removeFromIndex(String monthKey) async {
    try {
      final months = (await getSavedPlanMonths()).toSet();
      months.remove(monthKey);
      final list = months.toList()..sort((a, b) => b.compareTo(a));
      await _storage.write(key: _indexStorageKey, value: jsonEncode(list));
    } catch (_) {}
  }

  /// Generates a complete draft plan by pulling existing recurring bills,
  /// category budgets, active savings goals, and estimating net monthly income.
  Future<ZeroBaseBudgetPlan> generateDraftPlan({
    required String monthKey,
    double? declaredIncome,
    String? fundingPocketId,
  }) async {
    // Check if an existing plan is saved for this month
    final existing = await loadPlan(monthKey);
    if (existing != null) {
      if (declaredIncome != null && (declaredIncome - existing.declaredIncome).abs() > 1.0) {
        return existing.copyWith(
          declaredIncome: declaredIncome,
          updatedAt: DateTime.now(),
        );
      }
      return existing;
    }

    // Auto-detect or estimate declared income
    double income = declaredIncome ?? await _estimateDeclaredMonthlyIncome();
    if (income <= 0) {
      income = 10000000.0; // Sensible default: Rp 10.000.000
    }

    // Select default funding pocket if not passed
    final pockets = _pocketService.getAll();
    final pocketId = fundingPocketId ?? (pockets.isNotEmpty ? pockets.first.id : null);

    final allocations = <ZeroBaseAllocationItem>[];

    // 1. Gather Fixed Bills from Scheduler rules
    await _schedulerService.loadRules();
    final rules = _schedulerService.rules;
    final billRules = rules.where((r) => r.type == 'expense').toList();

    if (billRules.isNotEmpty) {
      for (final rule in billRules) {
        // Approximate monthly cost for frequency
        double monthlyCost = rule.amount;
        if (rule.frequency == RecurringFrequency.weekly) {
          monthlyCost = rule.amount * 4;
        } else if (rule.frequency == RecurringFrequency.daily) {
          monthlyCost = rule.amount * 30;
        }
        allocations.add(ZeroBaseAllocationItem(
          id: const Uuid().v4(),
          targetId: rule.id,
          name: rule.title.isNotEmpty ? rule.title : 'Fixed Bill',
          bucketType: ZeroBaseBucketType.fixedBill,
          allocatedAmount: monthlyCost,
          icon: 'receipt_long_rounded',
          notes: 'Recurring cadence: ${rule.frequency.label}',
        ));
      }
    } else {
      // Starter defaults for fixed commitments
      allocations.addAll([
        ZeroBaseAllocationItem(
          id: const Uuid().v4(),
          targetId: 'rent',
          name: 'Housing / Rent / Kos',
          bucketType: ZeroBaseBucketType.fixedBill,
          allocatedAmount: 2500000.0,
          icon: 'home_rounded',
        ),
        ZeroBaseAllocationItem(
          id: const Uuid().v4(),
          targetId: 'electricity',
          name: 'PLN Electricity & Water',
          bucketType: ZeroBaseBucketType.fixedBill,
          allocatedAmount: 600000.0,
          icon: 'bolt_rounded',
        ),
        ZeroBaseAllocationItem(
          id: const Uuid().v4(),
          targetId: 'wifi',
          name: 'IndiHome / WiFi & Phone',
          bucketType: ZeroBaseBucketType.fixedBill,
          allocatedAmount: 400000.0,
          icon: 'wifi_rounded',
        ),
      ]);
    }

    // 2. Gather Variable Category Envelopes from CategoryBudgetService
    final budgets = await _categoryBudgetService.getAllBudgets();
    if (budgets.isNotEmpty) {
      budgets.forEach((catId, budget) {
        allocations.add(ZeroBaseAllocationItem(
          id: const Uuid().v4(),
          targetId: catId,
          name: _formatCategoryName(catId),
          bucketType: ZeroBaseBucketType.categoryExpense,
          allocatedAmount: budget.monthlyLimit,
          icon: _getCategoryIcon(catId),
        ));
      });
    } else {
      // Starter default living envelopes
      CategoryBudgetService.defaultLimits.forEach((catId, limit) {
        allocations.add(ZeroBaseAllocationItem(
          id: const Uuid().v4(),
          targetId: catId,
          name: _formatCategoryName(catId),
          bucketType: ZeroBaseBucketType.categoryExpense,
          allocatedAmount: limit,
          icon: _getCategoryIcon(catId),
        ));
      });
    }

    // 3. Gather Goal & Savings Envelopes from GoalService
    final goals = _goalService.goals;
    if (goals.isNotEmpty) {
      for (final goal in goals) {
        allocations.add(ZeroBaseAllocationItem(
          id: const Uuid().v4(),
          targetId: goal.id,
          name: goal.title,
          bucketType: ZeroBaseBucketType.goalSavings,
          allocatedAmount: goal.allocatedAmount > 0
              ? goal.allocatedAmount
              : (goal.targetAmount * 0.1).clamp(250000.0, 1500000.0),
          icon: 'flag_rounded',
        ));
      }
    } else {
      allocations.add(ZeroBaseAllocationItem(
        id: const Uuid().v4(),
        targetId: 'emergency_fund',
        name: 'Emergency Cushion Fund',
        bucketType: ZeroBaseBucketType.goalSavings,
        allocatedAmount: 1500000.0,
        icon: 'savings_rounded',
      ));
    }

    final now = DateTime.now();
    final draft = ZeroBaseBudgetPlan(
      id: const Uuid().v4(),
      monthKey: monthKey,
      declaredIncome: income,
      fundingPocketId: pocketId,
      allocations: allocations,
      createdAt: now,
      updatedAt: now,
      isApplied: false,
    );

    return draft;
  }

  /// Automatically sweep 100% of remaining unallocated cash into a designated target envelope.
  /// Resulting plan has unallocatedCash == 0.0.
  ZeroBaseBudgetPlan sweepRemainderToTarget({
    required ZeroBaseBudgetPlan plan,
    required String targetId,
  }) {
    final remainder = plan.unallocatedCash;
    if (remainder.abs() < 1.0) return plan; // Already balanced to Rp 0

    final updated = plan.allocations.map((item) {
      if (item.targetId == targetId || item.id == targetId) {
        final newAmt = (item.allocatedAmount + remainder).clamp(0.0, double.infinity);
        return item.copyWith(allocatedAmount: newAmt);
      }
      return item;
    }).toList();

    return plan.copyWith(
      allocations: updated,
      updatedAt: DateTime.now(),
    );
  }

  /// Pro-rate or auto-scale down variable category envelopes when over-allocated.
  /// Balances unallocated cash back to Rp 0.
  ZeroBaseBudgetPlan autoScaleDiscretionaryToZero({
    required ZeroBaseBudgetPlan plan,
  }) {
    if (plan.unallocatedCash >= 0) return plan; // Not in deficit

    final overage = -plan.unallocatedCash;
    final variableItems = plan.allocations
        .where((a) => a.bucketType == ZeroBaseBucketType.categoryExpense)
        .toList();

    if (variableItems.isEmpty) return plan;

    final totalVariable =
        variableItems.fold(0.0, (sum, a) => sum + a.allocatedAmount);
    if (totalVariable <= 0) return plan;

    // Scale each variable item down proportionally
    final updated = plan.allocations.map((item) {
      if (item.bucketType == ZeroBaseBucketType.categoryExpense) {
        final proportion = item.allocatedAmount / totalVariable;
        final deduction = overage * proportion;
        final newAmt = (item.allocatedAmount - deduction).clamp(0.0, double.infinity);
        return item.copyWith(allocatedAmount: newAmt.roundToDouble());
      }
      return item;
    }).toList();

    final scaledPlan = plan.copyWith(
      allocations: updated,
      updatedAt: DateTime.now(),
    );

    // Fine-tune rounding difference into first category item
    final residualDiff = scaledPlan.unallocatedCash;
    if (residualDiff.abs() >= 1.0 && updated.isNotEmpty) {
      for (int i = 0; i < updated.length; i++) {
        if (updated[i].bucketType == ZeroBaseBucketType.categoryExpense) {
          final adjusted = (updated[i].allocatedAmount + residualDiff).clamp(0.0, double.infinity);
          updated[i] = updated[i].copyWith(allocatedAmount: adjusted);
          break;
        }
      }
    }

    return plan.copyWith(
      allocations: updated,
      updatedAt: DateTime.now(),
    );
  }

  /// Applies a strategic ratio preset (50/30/20, 70/20/10, etc.) across buckets.
  ZeroBaseBudgetPlan applyRatioPreset({
    required ZeroBaseBudgetPlan plan,
    required ZeroBaseRatioPreset preset,
  }) {
    final income = plan.declaredIncome;
    if (income <= 0) return plan;

    final targetFixed = income * preset.fixedRatio;
    final targetCategory = income * preset.categoryRatio;
    final targetGoal = income * preset.goalRatio;

    final fixedItems = plan.allocations
        .where((a) => a.bucketType == ZeroBaseBucketType.fixedBill)
        .toList();
    final catItems = plan.allocations
        .where((a) => a.bucketType == ZeroBaseBucketType.categoryExpense)
        .toList();
    final goalItems = plan.allocations
        .where((a) => a.bucketType == ZeroBaseBucketType.goalSavings)
        .toList();

    final currentFixedTotal =
        fixedItems.fold(0.0, (s, a) => s + a.allocatedAmount);
    final currentCatTotal = catItems.fold(0.0, (s, a) => s + a.allocatedAmount);
    final currentGoalTotal =
        goalItems.fold(0.0, (s, a) => s + a.allocatedAmount);

    final updated = plan.allocations.map((item) {
      if (item.bucketType == ZeroBaseBucketType.fixedBill && currentFixedTotal > 0) {
        final share = item.allocatedAmount / currentFixedTotal;
        return item.copyWith(allocatedAmount: (targetFixed * share).roundToDouble());
      } else if (item.bucketType == ZeroBaseBucketType.categoryExpense && currentCatTotal > 0) {
        final share = item.allocatedAmount / currentCatTotal;
        return item.copyWith(allocatedAmount: (targetCategory * share).roundToDouble());
      } else if (item.bucketType == ZeroBaseBucketType.goalSavings && currentGoalTotal > 0) {
        final share = item.allocatedAmount / currentGoalTotal;
        return item.copyWith(allocatedAmount: (targetGoal * share).roundToDouble());
      }
      return item;
    }).toList();

    var resultPlan = plan.copyWith(
      allocations: updated,
      updatedAt: DateTime.now(),
    );

    // Fine-tune any rounding diff into the first goal item or first category item
    final diff = resultPlan.unallocatedCash;
    if (diff.abs() >= 1.0) {
      final goalIndex = updated.indexWhere((a) => a.bucketType == ZeroBaseBucketType.goalSavings);
      if (goalIndex != -1) {
        updated[goalIndex] = updated[goalIndex].copyWith(
          allocatedAmount: (updated[goalIndex].allocatedAmount + diff).clamp(0.0, double.infinity),
        );
      } else if (updated.isNotEmpty) {
        updated[0] = updated[0].copyWith(
          allocatedAmount: (updated[0].allocatedAmount + diff).clamp(0.0, double.infinity),
        );
      }
      resultPlan = resultPlan.copyWith(allocations: updated);
    }

    return resultPlan;
  }

  /// Commits and applies the Zero-Base Budget plan to the active system:
  /// - Configures monthly limits in CategoryBudgetService
  /// - Persists plan with isApplied = true
  Future<void> applyPlanToSystem(ZeroBaseBudgetPlan plan) async {
    // 1. Apply category budget caps
    for (final item in plan.allocations) {
      if (item.bucketType == ZeroBaseBucketType.categoryExpense) {
        await _categoryBudgetService.setBudget(
          categoryId: item.targetId,
          monthlyLimit: item.allocatedAmount,
        );
      }
    }

    // 2. Persist plan
    final appliedPlan = plan.copyWith(
      isApplied: true,
      updatedAt: DateTime.now(),
    );
    await savePlan(appliedPlan);
  }

  Future<double> _estimateDeclaredMonthlyIncome() async {
    try {
      // 1. Check recurring income rules
      await _schedulerService.loadRules();
      final incomeRules =
          _schedulerService.rules.where((r) => r.type == 'income').toList();
      if (incomeRules.isNotEmpty) {
        final total = incomeRules.fold<double>(
            0.0, (double sum, r) => sum + r.amount);
        return total;
      }

      // 2. Check previous month income from transaction ledger
      final now = DateTime.now();
      final prevMonth = DateTime(now.year, now.month - 1, 1);
      final prevTxs = _txService.getMonthTransactions(prevMonth);
      final incomeTxs = prevTxs.where((tx) => tx.type.name == 'income');
      final totalIncome =
          incomeTxs.fold<double>(0.0, (double sum, tx) => sum + tx.amount);
      if (totalIncome > 0) {
        return totalIncome;
      }
    } catch (_) {}
    return 10000000.0;
  }

  String _formatCategoryName(String id) {
    switch (id.toLowerCase()) {
      case 'food':
        return 'Food & Dining';
      case 'transport':
        return 'Transportation';
      case 'entertainment':
        return 'Entertainment & Leisure';
      case 'utilities':
        return 'Utilities & Bills';
      case 'shopping':
        return 'Shopping & Essentials';
      case 'health':
        return 'Healthcare & Wellness';
      default:
        return id.substring(0, 1).toUpperCase() + id.substring(1);
    }
  }

  String _getCategoryIcon(String id) {
    switch (id.toLowerCase()) {
      case 'food':
        return 'restaurant_rounded';
      case 'transport':
        return 'directions_car_rounded';
      case 'entertainment':
        return 'sports_esports_rounded';
      case 'utilities':
        return 'electric_bolt_rounded';
      case 'shopping':
        return 'shopping_bag_rounded';
      case 'health':
        return 'local_hospital_rounded';
      default:
        return 'category_rounded';
    }
  }
}
