import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/data/models/recurring_transaction.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/domain/services/supabase_auth_service.dart';
import 'package:peggy/domain/services/notification_service.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';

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

  factory SchedulerService() => _instance;
  SchedulerService._internal();

  bool get isRunning => _isRunning;
  List<RecurringTransaction> get rules => List.unmodifiable(_rules);

  Future<void> loadRules() async {
    if (_loaded) return;
    try {
      final json = await _storage.read(key: _storageKey);
      if (json != null) {
        final list = jsonDecode(json) as List<dynamic>;
        _rules = list
            .map((e) => RecurringTransaction.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {
      _rules = [];
    }
    _loaded = true;
  }

  Future<void> _saveRules() async {
    final json = jsonEncode(_rules.map((r) => r.toJson()).toList());
    await _storage.write(key: _storageKey, value: json);
  }

  Future<RecurringTransaction> addRule({
    required String title,
    required double amount,
    required String type,
    required String category,
    required RecurringFrequency frequency,
    String? description,
    DateTime? nextExecutionDate,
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
    return _rules.where((r) => r.isActive && !r.effectiveNextExecutionDate.isAfter(now)).length;
  }

  /// Send reminder notifications for transactions due in the next 24 hours
  int sendDueReminders() {
    final now = DateTime.now();
    final threshold = now.add(const Duration(hours: 24));
    final upcoming = _rules.where(
      (r) => r.isActive &&
          r.effectiveNextExecutionDate.isAfter(now) &&
          !r.effectiveNextExecutionDate.isAfter(threshold),
    ).toList();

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
      final now = DateTime.now();
      final due = _rules
          .where((r) => r.isActive && !r.effectiveNextExecutionDate.isAfter(now))
          .toList();

      for (final rule in due) {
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
        );
        try {
          await _txService.addTransaction(tx);
          DateTime nextDate = rule.computeNextDate(fromDate: rule.nextExecutionDate);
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
        } catch (_) {
          // Continue processing remaining rules on individual failure
        }
      }
      if (created > 0) await _saveRules();
    } catch (_) {
      // Handle scheduler errors silently
    } finally {
      _isRunning = false;
    }

    return created;
  }

  /// Immediately executes a single recurring rule by ID, creating a completed ledger
  /// transaction, advancing the cadence anchor cleanly to the following cycle, and
  /// clearing any active snooze window.
  Future<Transaction> executeRuleNow(String id, {bool bypassAuth = false}) async {
    if (!_authService.isAuthenticated && !bypassAuth) {
      throw StateError('User not authenticated');
    }
    await loadRules();
    final idx = _rules.indexWhere((r) => r.id == id);
    if (idx < 0) {
      throw StateError('Recurring rule not found: $id');
    }
    final rule = _rules[idx];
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
      description: rule.description ?? 'Executed recurring commitment: ${rule.title}',
    );

    await _txService.addTransaction(tx);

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


  /// Sync local recurring rules with backend
  Future<void> syncWithRemote({ApiDataService? api}) async {
    try {
      await loadRules();
      final client = api ?? ApiDataService();
      final payload = _rules.map((r) => r.toJson()).toList();
      await client.syncRecurringRules(payload);
    } catch (_) {
      // Offline fallback: local rules remain authoritative locally
    }
  }

  void clearRulesForTesting() {
    _rules.clear();
    _loaded = true;
  }

  void addRuleForTesting(RecurringTransaction rule) {
    _rules.add(rule);
    _loaded = true;
  }
}
