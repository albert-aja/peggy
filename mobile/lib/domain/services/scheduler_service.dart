import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/data/models/recurring_transaction.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/domain/services/supabase_auth_service.dart';
import 'package:peggy/domain/services/notification_service.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';

class SchedulerService {
  static final SchedulerService _instance = SchedulerService._internal();
  static const _storageKey = 'recurring_transactions_v1';

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final TransactionService _txService = TransactionService();
  final SupabaseAuthService _authService = SupabaseAuthService();
  final NotificationService _notificationService = NotificationService();

  List<RecurringTransaction> _rules = [];
  bool _isRunning = false;
  bool _loaded = false;
  String? _loadedScope;
  String? Function()? _scopeForTesting;
  String? get _scope => _scopeForTesting != null
      ? _scopeForTesting!()
      : _authService.currentUserId;

  factory SchedulerService() => _instance;
  SchedulerService._internal();

  bool get isRunning => _isRunning;
  List<RecurringTransaction> get rules =>
      _loaded && _loadedScope == _scope ? List.unmodifiable(_rules) : [];

  Future<void> loadRules() async {
    final scope = _scope;
    if (_loaded && _loadedScope == scope) return;
    _rules = [];
    _loaded = false;
    _loadedScope = scope;
    try {
      final json = await _storage.read(
        key: scope == null ? _storageKey : '${_storageKey}_$scope',
      );
      if (_scope != scope || _loadedScope != scope) {
        throw StateError('Account changed while loading recurring rules');
      }
      if (json != null) {
        final list = jsonDecode(json);
        if (list is! List<dynamic>) {
          throw const FormatException('Recurring storage must contain a list');
        }
        final parsed = <RecurringTransaction>[];
        for (final item in list) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException('Invalid recurring rule record');
          }
          try {
            parsed.add(RecurringTransaction.fromJson(item));
          } on TypeError {
            throw const FormatException('Invalid recurring rule fields');
          }
        }
        _rules = parsed;
      }
    } on Exception {
      _loaded = false;
      rethrow;
    }
    _loaded = true;
  }

  Future<void> _saveRules() async {
    final scope = _loadedScope;
    if (_scope != scope) {
      throw StateError('Account changed before saving recurring rules');
    }
    final json = jsonEncode(_rules.map((r) => r.toJson()).toList());
    try {
      await _storage.write(
        key: scope == null ? _storageKey : '${_storageKey}_$scope',
        value: json,
      );
    } on Exception {
      if (_loadedScope == scope) {
        _loaded = false;
        _rules = [];
      }
      rethrow;
    }
    if (_scope != scope || _loadedScope != scope) {
      throw StateError('Account changed while saving recurring rules');
    }
  }

  Future<RecurringTransaction> addRule({
    required String title,
    required double amount,
    required String type,
    required String category,
    required RecurringFrequency frequency,
    String? description,
    DateTime? nextExecutionDate,
    int? pocketId,
    String? currency,
    bool isActive = true,
  }) async {
    await loadRules();
    final now = DateTime.now();
    final rule = RecurringTransaction(
      id: const Uuid().v4(),
      title: title,
      amount: amount,
      type: type,
      category: category,
      frequency: frequency,
      startDate: now,
      nextExecutionDate: nextExecutionDate ?? now,
      description: description,
      pocketId: pocketId,
      currency: currency,
      isActive: isActive,
    );
    _rules.add(rule);
    await _saveRules();
    return rule;
  }

  Future<void> updateRule(RecurringTransaction rule) async {
    await loadRules();
    final idx = _rules.indexWhere((r) => r.id == rule.id);
    if (idx >= 0) {
      _rules[idx] = rule;
      await _saveRules();
    }
  }

  Future<void> toggleRuleActive(String id) async {
    await loadRules();
    final idx = _rules.indexWhere((r) => r.id == id);
    if (idx >= 0) {
      final current = _rules[idx];
      _rules[idx] = current.copyWith(isActive: !current.isActive);
      await _saveRules();
    }
  }

  Future<void> deleteRule(String id) async {
    await loadRules();
    _rules.removeWhere((r) => r.id == id);
    await _saveRules();
  }

  Future<RecurringTransaction> snoozeRule(String id, DateTime untilDate) async {
    await loadRules();
    final idx = _rules.indexWhere((r) => r.id == id);
    if (idx < 0) {
      throw StateError('Recurring rule not found: $id');
    }
    final rule = _rules[idx];
    final updated = rule.copyWith(snoozedUntil: untilDate);
    _rules[idx] = updated;
    await _saveRules();
    return updated;
  }

  Future<RecurringTransaction> unsnoozeRule(String id) async {
    await loadRules();
    final idx = _rules.indexWhere((r) => r.id == id);
    if (idx < 0) {
      throw StateError('Recurring rule not found: $id');
    }
    final rule = _rules[idx];
    final updated = rule.copyWith(clearSnooze: true);
    _rules[idx] = updated;
    await _saveRules();
    return updated;
  }

  /// Skips a single upcoming or due occurrence without deleting or corrupting
  /// the overarching recurring rule. Advances next execution date to the following cycle.
  Future<RecurringTransaction> skipRuleOccurrence(String id) async {
    await loadRules();
    final idx = _rules.indexWhere((r) => r.id == id);
    if (idx < 0) {
      throw StateError('Recurring rule not found: $id');
    }
    final rule = _rules[idx];
    final now = DateTime.now();

    // Advance nextExecutionDate from original cadence base
    DateTime nextDate = rule.computeNextDate(fromDate: rule.nextExecutionDate);
    // Ensure next date is strictly in the future
    while (!nextDate.isAfter(now)) {
      nextDate = rule.computeNextDate(fromDate: nextDate);
    }

    final updated = rule.copyWith(
      nextExecutionDate: nextDate,
      clearSnooze: true,
      lastSkippedDate: now,
    );
    _rules[idx] = updated;
    await _saveRules();
    return updated;
  }

  /// Get count of rules that are due right now
  int getDueRulesCount() {
    final now = DateTime.now();
    return rules
        .where((r) => r.isActive && !r.effectiveNextExecutionDate.isAfter(now))
        .length;
  }

  /// Send reminder notifications for transactions due in the next 24 hours
  int sendDueReminders() {
    final now = DateTime.now();
    final threshold = now.add(const Duration(hours: 24));
    final upcoming = rules
        .where(
          (r) =>
              r.isActive &&
              r.effectiveNextExecutionDate.isAfter(now) &&
              !r.effectiveNextExecutionDate.isAfter(threshold),
        )
        .toList();

    for (final rule in upcoming) {
      _notificationService.dispatchRecurringNotification(
        title: rule.title,
        amount: rule.amount,
        type: rule.type,
        isReminder: true,
      );
    }
    return upcoming.length;
  }

  /// Execute all recurring transactions that are due. Returns count of created transactions.
  Future<int> executeScheduledTransactions({bool bypassAuth = false}) async {
    if (!_authService.isAuthenticated && !bypassAuth) return 0;
    if (_isRunning) return 0;
    _isRunning = true;
    int created = 0;

    try {
      await loadRules();
      final executionScope = _scope;
      final now = DateTime.now();
      final due = _rules
          .where(
            (r) => r.isActive && !r.effectiveNextExecutionDate.isAfter(now),
          )
          .toList();

      for (final rule in due) {
        if (_scope != executionScope) {
          throw StateError('Account changed during recurring execution');
        }
        try {
          _validateFunding(rule);
          final tx = Transaction(
            id: const Uuid().v4(),
            title: rule.title,
            amount: rule.amount,
            type: rule.type == 'income'
                ? TransactionType.income
                : TransactionType.expense,
            category: rule.category,
            date: now,
            description: rule.description,
            pocketId: rule.pocketId,
          );
          await _txService.addTransaction(tx);
          if (_scope != executionScope || _loadedScope != executionScope) {
            throw StateError(
              'Account changed after recurring transaction save',
            );
          }
          DateTime nextDate = rule.computeNextDate(
            fromDate: rule.nextExecutionDate,
          );
          while (!nextDate.isAfter(now)) {
            nextDate = rule.computeNextDate(fromDate: nextDate);
          }
          final updated = rule.copyWith(
            nextExecutionDate: nextDate,
            clearSnooze: true,
          );
          final idx = _rules.indexWhere((r) => r.id == rule.id);
          if (idx >= 0) _rules[idx] = updated;

          // Dispatch in-app transaction notification
          _notificationService.dispatchRecurringNotification(
            title: rule.title,
            amount: rule.amount,
            type: rule.type,
            isReminder: false,
          );

          created++;
        } on Exception catch (error) {
          debugPrint('Recurring execution failed: ${error.runtimeType}');
        }
      }
      if (created > 0) await _saveRules();
    } on Exception catch (error) {
      debugPrint('Recurring scheduler stopped: ${error.runtimeType}');
    } finally {
      _isRunning = false;
    }

    return created;
  }

  /// Immediately executes a single recurring rule by ID, creating a completed ledger
  /// transaction, advancing the cadence anchor cleanly to the following cycle, and
  /// clearing any active snooze window.
  Future<Transaction> executeRuleNow(
    String id, {
    bool bypassAuth = false,
  }) async {
    if (!_authService.isAuthenticated && !bypassAuth) {
      throw StateError('User not authenticated');
    }
    await loadRules();
    final executionScope = _scope;
    final idx = _rules.indexWhere((r) => r.id == id);
    if (idx < 0) {
      throw StateError('Recurring rule not found: $id');
    }
    final rule = _rules[idx];
    _validateFunding(rule);
    final now = DateTime.now();

    final tx = Transaction(
      id: const Uuid().v4(),
      title: rule.title,
      amount: rule.amount,
      type: rule.type == 'income'
          ? TransactionType.income
          : TransactionType.expense,
      category: rule.category,
      date: now,
      description:
          rule.description ?? 'Executed recurring commitment: ${rule.title}',
      pocketId: rule.pocketId,
    );

    await _txService.addTransaction(tx);
    if (_scope != executionScope || _loadedScope != executionScope) {
      throw StateError('Account changed after recurring transaction save');
    }

    DateTime nextDate = rule.computeNextDate(fromDate: rule.nextExecutionDate);
    while (!nextDate.isAfter(now)) {
      nextDate = rule.computeNextDate(fromDate: nextDate);
    }
    final updated = rule.copyWith(
      nextExecutionDate: nextDate,
      clearSnooze: true,
    );
    _rules[idx] = updated;
    await _saveRules();

    _notificationService.dispatchRecurringNotification(
      title: rule.title,
      amount: rule.amount,
      type: rule.type,
      isReminder: false,
    );

    return tx;
  }

  void _validateFunding(RecurringTransaction rule) {
    if (_scope != _loadedScope) {
      throw StateError('Account changed before recurring execution');
    }
    if (rule.pocketId == null) {
      return; // Existing unlinked schedules keep their behavior.
    }
    final pocket = PocketService().getPocketById(rule.pocketId.toString());
    if (pocket == null || rule.currency != pocket.currency || pocket.isShared) {
      throw StateError('Review recurring pocket and currency before execution');
    }
  }

  /// Sync local recurring rules with backend
  Future<void> syncWithRemote({ApiDataService? api}) async {
    try {
      await loadRules();
      final client = api ?? ApiDataService();
      final payload = _rules.map((r) => r.toJson()).toList();
      await client.syncRecurringRules(payload);
    } on Exception catch (error) {
      debugPrint('Recurring sync unavailable: ${error.runtimeType}');
    }
  }

  @visibleForTesting
  void clearRulesForTesting({String? Function()? scopeProvider}) {
    _scopeForTesting = scopeProvider;
    _rules.clear();
    _loaded = true;
    _loadedScope = _scope;
  }

  void addRuleForTesting(RecurringTransaction rule) {
    _rules.add(rule);
    _loaded = true;
  }
}
