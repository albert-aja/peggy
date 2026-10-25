import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:peggy/data/models/category_budget.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/entities/category_budget_entity.dart';
import 'package:peggy/domain/services/notification_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';

/// Domain service managing category budgets, burn-rate pace calculations,
/// alert threshold triggering, and monthly budget CSV reporting.
class CategoryBudgetService {
  static final CategoryBudgetService _instance = CategoryBudgetService._internal();
  static const _storageKey = 'category_budgets_v1';

  final FlutterSecureStorage _storage;
  final TransactionService _txService;
  final NotificationService _notificationService;

  final Map<String, CategoryBudget> _budgets = {};
  bool _loaded = false;

  factory CategoryBudgetService({
    FlutterSecureStorage? storage,
    TransactionService? txService,
    NotificationService? notificationService,
  }) {
    if (storage != null || txService != null || notificationService != null) {
      return CategoryBudgetService._custom(
        storage ?? const FlutterSecureStorage(),
        txService ?? TransactionService(),
        notificationService ?? NotificationService(),
      );
    }
    return _instance;
  }

  CategoryBudgetService._internal()
      : _storage = const FlutterSecureStorage(),
        _txService = TransactionService(),
        _notificationService = NotificationService();

  CategoryBudgetService._custom(this._storage, this._txService, this._notificationService);

  /// Default starter category budgets for popular categories
  static final Map<String, double> defaultLimits = {
    'food': 2500000.0,
    'transport': 800000.0,
    'entertainment': 1000000.0,
    'utilities': 1200000.0,
    'shopping': 1500000.0,
    'health': 750000.0,
  };

  /// Load budgets from secure storage, with starter defaults if first run
  Future<void> loadBudgets() async {
    if (_loaded) return;
    try {
      final json = await _storage.read(key: _storageKey);
      if (json != null && json.isNotEmpty) {
        final map = jsonDecode(json) as Map<String, dynamic>;
        _budgets.clear();
        for (final entry in map.entries) {
          _budgets[entry.key] = CategoryBudget.fromJson(entry.value as Map<String, dynamic>);
        }
      } else {
        // Initialize with default starter budgets
        _budgets.clear();
        final now = DateTime.now();
        defaultLimits.forEach((catId, limit) {
          _budgets[catId] = CategoryBudget(
            categoryId: catId,
            monthlyLimit: limit,
            rollover: false,
            warningThreshold: 0.80,
            updatedAt: now,
          );
        });
        await _saveBudgets();
      }
    } catch (_) {
      // Offline fallback
    }
    _loaded = true;
  }

  Future<void> _saveBudgets() async {
    final map = _budgets.map((k, v) => MapEntry(k, v.toJson()));
    await _storage.write(key: _storageKey, value: jsonEncode(map));
  }

  /// Get current configured budgets map
  Future<Map<String, CategoryBudget>> getAllBudgets() async {
    await loadBudgets();
    return Map.unmodifiable(_budgets);
  }

  /// Get budget for a specific category
  Future<CategoryBudget?> getBudgetForCategory(String categoryId) async {
    await loadBudgets();
    return _budgets[categoryId.toLowerCase()];
  }

  /// Set or update budget for a category
  Future<CategoryBudget> setBudget({
    required String categoryId,
    required double monthlyLimit,
    bool rollover = false,
    double warningThreshold = 0.80,
  }) async {
    await loadBudgets();
    final key = categoryId.toLowerCase();
    final budget = CategoryBudget(
      categoryId: key,
      monthlyLimit: monthlyLimit,
      rollover: rollover,
      warningThreshold: warningThreshold,
      updatedAt: DateTime.now(),
    );
    _budgets[key] = budget;
    await _saveBudgets();
    return budget;
  }

  /// Remove budget for a category
  Future<void> removeBudget(String categoryId) async {
    await loadBudgets();
    final key = categoryId.toLowerCase();
    if (_budgets.containsKey(key)) {
      _budgets.remove(key);
      await _saveBudgets();
    }
  }

  /// Calculate comprehensive budget vs actual report for a given month
  Future<CategoryBudgetSummaryReport> getBudgetReport({DateTime? month}) async {
    await loadBudgets();
    final targetMonth = month ?? DateTime.now();
    final allMonthTxs = _txService.getMonthTransactions(targetMonth);

    // Sum actual spending per category
    final Map<String, double> actualSpentMap = {};
    for (final tx in allMonthTxs) {
      if (tx.type == TransactionType.expense && !tx.isDeleted && !tx.isVoided) {
        if (tx.isSplit) {
          for (final split in tx.splits!) {
            final key = split.category.toLowerCase();
            actualSpentMap[key] = (actualSpentMap[key] ?? 0.0) + split.amount;
          }
        } else {
          final key = tx.category.toLowerCase();
          actualSpentMap[key] = (actualSpentMap[key] ?? 0.0) + tx.amount;
        }
      }
    }

    // Days calculation
    final daysInMonth = DateTime(targetMonth.year, targetMonth.month + 1, 0).day;
    final isCurrentMonth = targetMonth.year == DateTime.now().year && targetMonth.month == DateTime.now().month;
    final currentDay = isCurrentMonth ? DateTime.now().day : daysInMonth;

    // Previous month spending for rollover calculation
    Map<String, double> prevSpentMap = {};
    final prevMonth = DateTime(targetMonth.year, targetMonth.month - 1);
    final prevMonthTxs = _txService.getMonthTransactions(prevMonth);
    for (final tx in prevMonthTxs) {
      if (tx.type == TransactionType.expense && !tx.isDeleted && !tx.isVoided) {
        if (tx.isSplit) {
          for (final split in tx.splits!) {
            final key = split.category.toLowerCase();
            prevSpentMap[key] = (prevSpentMap[key] ?? 0.0) + split.amount;
          }
        } else {
          final key = tx.category.toLowerCase();
          prevSpentMap[key] = (prevSpentMap[key] ?? 0.0) + tx.amount;
        }
      }
    }

    final List<CategoryBudgetReportItem> items = [];

    // Include all configured budgets
    for (final entry in _budgets.entries) {
      final catId = entry.key;
      final budget = entry.value;
      final spent = actualSpentMap[catId] ?? 0.0;

      double rolloverAmount = 0.0;
      if (budget.rollover) {
        final prevSpent = prevSpentMap[catId] ?? 0.0;
        final unused = budget.monthlyLimit - prevSpent;
        if (unused > 0) rolloverAmount = unused;
      }

      items.add(CategoryBudgetReportItem(
        categoryId: catId,
        categoryName: _formatCategoryName(catId),
        monthlyLimit: budget.monthlyLimit,
        actualSpent: spent,
        rolloverAmount: rolloverAmount,
        warningThreshold: budget.warningThreshold,
        totalDaysInMonth: daysInMonth,
        currentDayOfMonth: currentDay,
      ));
    }

    // Sort by largest spent descending
    items.sort((a, b) => b.actualSpent.compareTo(a.actualSpent));

    return CategoryBudgetSummaryReport(
      month: targetMonth,
      items: items,
    );
  }

  /// Check threshold warnings (80% or 100%) and dispatch alerts
  Future<int> checkAndDispatchBudgetAlerts({DateTime? month}) async {
    final report = await getBudgetReport(month: month);
    int alertsSent = 0;

    for (final item in report.items) {
      if (item.status == BudgetStatus.exceeded) {
        _notificationService.dispatchBudgetAlert(
          title: 'Budget Exceeded: ${item.categoryName}',
          message: 'You have spent Rp ${item.actualSpent.toStringAsFixed(0)} (exceeded limit of Rp ${item.effectiveLimit.toStringAsFixed(0)} by Rp ${item.overspent.toStringAsFixed(0)}).',
        );
        alertsSent++;
      } else if (item.status == BudgetStatus.warning) {
        _notificationService.dispatchBudgetAlert(
          title: 'Budget Alert: ${item.categoryName}',
          message: 'You have used ${(item.progressRatio * 100).toStringAsFixed(0)}% of your Rp ${item.effectiveLimit.toStringAsFixed(0)} monthly limit.',
        );
        alertsSent++;
      }
    }

    return alertsSent;
  }

  /// Export budget performance report as a CSV formatted string
  Future<String> exportBudgetReportToCsv({DateTime? month}) async {
    final report = await getBudgetReport(month: month);
    final monthStr = '${report.month.year}-${report.month.month.toString().padLeft(2, '0')}';

    final buffer = StringBuffer();
    buffer.writeln('Category,Monthly Limit,Rollover,Effective Limit,Actual Spent,Variance,Used %,Burn Rate/Day,Projected End,Status');

    for (final item in report.items) {
      final safeCat = '"${item.categoryName.replaceAll('"', '""')}"';
      final limit = item.monthlyLimit.toStringAsFixed(2);
      final rollover = item.rolloverAmount.toStringAsFixed(2);
      final effective = item.effectiveLimit.toStringAsFixed(2);
      final spent = item.actualSpent.toStringAsFixed(2);
      final variance = item.variance.toStringAsFixed(2);
      final pct = (item.progressRatio * 100).toStringAsFixed(1);
      final burn = item.dailyBurnRate.toStringAsFixed(2);
      final projected = item.projectedMonthEnd.toStringAsFixed(2);
      final status = item.status.name;

      buffer.writeln('$safeCat,$limit,$rollover,$effective,$spent,$variance,$pct%,$burn,$projected,$status');
    }

    // Append summary totals row
    buffer.writeln('"TOTAL",${report.totalBudget.toStringAsFixed(2)},0.00,${report.totalBudget.toStringAsFixed(2)},${report.totalSpent.toStringAsFixed(2)},${(report.totalSpent - report.totalBudget).toStringAsFixed(2)},${(report.overallProgressRatio * 100).toStringAsFixed(1)}%,-,-,${report.exceededCount > 0 ? "exceeded" : (report.warningCount > 0 ? "warning" : "onTrack")}');

    return buffer.toString();
  }

  String _formatCategoryName(String id) {
    switch (id.toLowerCase()) {
      case 'food':
        return 'Food & Dining';
      case 'transport':
        return 'Transportation';
      case 'utilities':
        return 'Utilities & Bills';
      case 'entertainment':
        return 'Entertainment';
      case 'shopping':
        return 'Shopping';
      case 'health':
        return 'Health & Medical';
      default:
        if (id.isEmpty) return 'Uncategorized';
        return id[0].toUpperCase() + id.substring(1);
    }
  }

  void resetForTesting() {
    _budgets.clear();
    _loaded = true;
  }

  void addBudgetForTesting(CategoryBudget budget) {
    _budgets[budget.categoryId.toLowerCase()] = budget;
    _loaded = true;
  }
}
