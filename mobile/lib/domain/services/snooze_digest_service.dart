import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/models/financial_obligation.dart';
import 'package:peggy/data/models/recurring_transaction.dart';
import 'package:peggy/data/models/notification_model.dart';
import 'package:peggy/data/models/snooze_digest_item.dart';
import 'package:peggy/domain/services/financial_obligation_service.dart';
import 'package:peggy/domain/services/notification_preferences_service.dart';
import 'package:peggy/domain/services/notification_service.dart';
import 'package:peggy/domain/services/scheduler_service.dart';

/// Domain service powering the Smart Auto-Unpause Snooze Digest engine.
///
/// Dispatches daily morning notifications and delivers 1-tap resolution
/// options ("Execute Now", "Re-Snooze +3 Days", "Skip Cycle") for snoozed
/// commitments spanning both automated recurring scheduler rules and
/// calendar financial obligations.
class SnoozeDigestService {
  static final SnoozeDigestService _instance = SnoozeDigestService._internal();

  static const String lastSentDateStorageKey =
      'notif_snooze_digest_last_sent_date_v1';

  final SchedulerService _scheduler;
  final FinancialObligationService _obligationService;
  final NotificationService _notificationService;
  final NotificationPreferencesService _prefs;
  SharedPreferences? _injectedPrefs;

  factory SnoozeDigestService({
    SchedulerService? scheduler,
    FinancialObligationService? obligationService,
    NotificationService? notificationService,
    NotificationPreferencesService? preferencesService,
    SharedPreferences? sharedPreferences,
  }) {
    if (scheduler != null ||
        obligationService != null ||
        notificationService != null ||
        preferencesService != null ||
        sharedPreferences != null) {
      return SnoozeDigestService._custom(
        scheduler ?? SchedulerService(),
        obligationService ?? FinancialObligationService(),
        notificationService ?? NotificationService(),
        preferencesService ?? NotificationPreferencesService(),
        sharedPreferences,
      );
    }
    return _instance;
  }

  SnoozeDigestService._internal()
      : _scheduler = SchedulerService(),
        _obligationService = FinancialObligationService(),
        _notificationService = NotificationService(),
        _prefs = NotificationPreferencesService(),
        _injectedPrefs = null;

  @visibleForTesting
  SnoozeDigestService.mock({
    SchedulerService? scheduler,
    FinancialObligationService? obligationService,
    NotificationService? notificationService,
    NotificationPreferencesService? preferencesService,
    SharedPreferences? sharedPreferences,
  })  : _scheduler = scheduler ?? SchedulerService(),
        _obligationService = obligationService ?? FinancialObligationService(),
        _notificationService = notificationService ?? NotificationService(),
        _prefs = preferencesService ?? NotificationPreferencesService(),
        _injectedPrefs = sharedPreferences;

  SnoozeDigestService._custom(
    this._scheduler,
    this._obligationService,
    this._notificationService,
    this._prefs,
    this._injectedPrefs,
  );

  Future<SharedPreferences> _getPrefs() async {
    if (_injectedPrefs != null) return _injectedPrefs!;
    return await SharedPreferences.getInstance();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Digest Generation & Scanning
  // ─────────────────────────────────────────────────────────────────────────

  /// Scans all active recurring commitments and obligations nearing the expiration
  /// of their snooze window.
  Future<SnoozeDigestSummary> generateDigest({
    DateTime? asOf,
    int? horizonHours,
  }) async {
    final now = asOf ?? DateTime.now();
    await _prefs.load();
    final horizon = horizonHours ?? _prefs.snoozeDigestHorizonHours;
    final threshold = now.add(Duration(hours: horizon));

    final items = <SnoozeDigestItem>[];

    // 1. Scan Automated Recurring Rules from SchedulerService
    try {
      await _scheduler.loadRules();
      for (final rule in _scheduler.rules) {
        if (!rule.isActive) continue;
        if (!rule.isSnoozed || rule.snoozedUntil == null) continue;

        final snoozeExpiry = rule.snoozedUntil!;
        // Include if expired or expiring within horizon window
        if (!snoozeExpiry.isAfter(threshold)) {
          items.add(
            SnoozeDigestItem(
              id: 'rule_${rule.id}',
              sourceId: rule.id,
              type: SnoozeCommitmentType.recurringRule,
              title: rule.title,
              amount: rule.amount,
              category: rule.category,
              snoozedUntil: snoozeExpiry,
              originalDueDate: rule.nextExecutionDate,
              cadenceLabel: rule.frequency.label,
              notes: rule.description,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('SnoozeDigest: error scanning recurring rules: $e');
    }

    // 2. Scan Calendar Financial Obligations from FinancialObligationService
    try {
      final obligations = await _obligationService.getAllObligations();
      for (final ob in obligations) {
        if (!ob.isSnoozed) continue;
        if (ob.status == ObligationStatus.fulfilled ||
            ob.status == ObligationStatus.skipped ||
            ob.status == ObligationStatus.cancelled) {
          continue;
        }

        DateTime? dueDateParsed;
        try {
          dueDateParsed = DateTime.parse(ob.dueDate);
        } catch (_) {
          continue;
        }

        DateTime? origDateParsed;
        if (ob.originalDueDate != null) {
          try {
            origDateParsed = DateTime.parse(ob.originalDueDate!);
          } catch (_) {}
        }

        // Compare date with threshold (end of threshold day)
        final endOfThreshold = DateTime(
          threshold.year,
          threshold.month,
          threshold.day,
          23,
          59,
          59,
        );

        if (!dueDateParsed.isAfter(endOfThreshold)) {
          items.add(
            SnoozeDigestItem(
              id: 'ob_${ob.id}',
              sourceId: ob.id,
              type: SnoozeCommitmentType.obligation,
              title: ob.title,
              amount: ob.amount,
              category: ob.category,
              snoozedUntil: dueDateParsed,
              originalDueDate: origDateParsed,
              cadenceLabel: ob.isRecurring ? 'Recurring' : 'Planned',
              notes: ob.notes,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('SnoozeDigest: error scanning financial obligations: $e');
    }

    // Sort items: earliest snooze expiration first
    items.sort((a, b) => a.snoozedUntil.compareTo(b.snoozedUntil));

    return SnoozeDigestSummary(
      generatedAt: now,
      items: items,
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Daily Morning Notification Evaluation & Dispatch
  // ─────────────────────────────────────────────────────────────────────────

  /// Evaluates whether the daily morning snooze digest should be sent right now.
  Future<bool> shouldSendDailyMorningDigest({DateTime? asOf}) async {
    final now = asOf ?? DateTime.now();
    await _prefs.load();

    if (!_prefs.snoozeDigestEnabled) return false;
    if (now.hour < _prefs.snoozeDigestMorningHour) return false;

    final prefs = await _getPrefs();
    final todayStr = DateFormat('yyyy-MM-dd').format(now);
    final lastSentDate = prefs.getString(lastSentDateStorageKey);

    if (lastSentDate == todayStr) {
      return false; // Already delivered digest today
    }

    final digest = await generateDigest(asOf: now);
    return digest.items.isNotEmpty;
  }

  /// Dispatches the daily morning snooze digest notification if applicable.
  Future<NotificationItem?> dispatchDailyMorningDigestNotification({
    DateTime? asOf,
    bool force = false,
  }) async {
    final now = asOf ?? DateTime.now();

    if (!force) {
      final shouldSend = await shouldSendDailyMorningDigest(asOf: now);
      if (!shouldSend) return null;
    }

    final summary = await generateDigest(asOf: now);
    if (summary.items.isEmpty) return null;

    final count = summary.totalCount;
    final title = '🌅 Morning Snooze Digest: $count commitment${count > 1 ? 's' : ''} waking up';
    final content =
        '$count snoozed bill${count > 1 ? 's' : ''} totaling ${summary.formattedTotal} are nearing their snooze window. 1-tap options: Execute Now, Re-Snooze +3d, or Skip Cycle.';

    final notif = _notificationService.dispatchSnoozeDigestNotification(
      title: title,
      content: content,
      itemCount: count,
      totalAmount: summary.totalAmount,
    );

    final prefs = await _getPrefs();
    final todayStr = DateFormat('yyyy-MM-dd').format(now);
    await prefs.setString(lastSentDateStorageKey, todayStr);

    return notif;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // 1-Tap Action Handlers
  // ─────────────────────────────────────────────────────────────────────────

  /// 1-Tap Option 1: "Execute Now"
  /// Immediately un-snoozes and records transaction in ledger, advancing
  /// base cadence cleanly and clearing the snooze window.
  Future<void> executeCommitmentNow(
    SnoozeDigestItem item, {
    bool bypassAuth = false,
  }) async {
    if (item.type == SnoozeCommitmentType.recurringRule) {
      await _scheduler.executeRuleNow(item.sourceId, bypassAuth: bypassAuth);
    } else if (item.type == SnoozeCommitmentType.obligation) {
      final ob = await _obligationService.getObligationById(item.sourceId);
      final pocketId = ob?.pocketId ?? 1;
      await _obligationService.fulfillObligation(
        obligationId: item.sourceId,
        pocketId: pocketId,
      );
    }
  }

  /// 1-Tap Option 2: "Re-Snooze +3 Days"
  /// Postpones the commitment by +3 days without corrupting the overarching
  /// recurring series or drifting cadence.
  Future<DateTime> resnoozeCommitmentPlus3Days(SnoozeDigestItem item) async {
    final now = DateTime.now();
    final baseDate = item.snoozedUntil.isAfter(now) ? item.snoozedUntil : now;
    final targetDate = baseDate.add(const Duration(days: 3));

    if (item.type == SnoozeCommitmentType.recurringRule) {
      await _scheduler.snoozeRule(item.sourceId, targetDate);
    } else if (item.type == SnoozeCommitmentType.obligation) {
      await _obligationService.snoozeObligation(item.sourceId, targetDate);
    }

    return targetDate;
  }

  /// 1-Tap Option 3: "Skip Cycle"
  /// Advances next execution to the subsequent cycle without creating any
  /// transaction or debiting any money from user envelopes.
  Future<void> skipCommitmentCycle(SnoozeDigestItem item) async {
    if (item.type == SnoozeCommitmentType.recurringRule) {
      await _scheduler.skipRuleOccurrence(item.sourceId);
    } else if (item.type == SnoozeCommitmentType.obligation) {
      await _obligationService.skipObligation(item.sourceId);
    }
  }

  /// Resets test storage marker.
  Future<void> resetSentDateForTesting() async {
    final prefs = await _getPrefs();
    await prefs.remove(lastSentDateStorageKey);
  }
}
