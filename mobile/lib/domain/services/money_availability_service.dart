import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/recurring_transaction.dart';
import 'package:peggy/data/models/subpocket.dart';
import 'package:peggy/domain/models/money_availability_summary.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/scheduler_service.dart';

/// Domain service responsible for computing the true "Safe-to-Spend" liquidity
/// by reconciling nominal cash with envelope allocations, upcoming recurring bills,
/// savings goals, and debt obligations while preventing double-counting.
class MoneyAvailabilityService {
  static final MoneyAvailabilityService _instance = MoneyAvailabilityService._internal();

  final PocketService _pocketService;
  final SchedulerService _schedulerService;

  final ValueNotifier<MoneyAvailabilitySummary> availabilityNotifier =
      ValueNotifier<MoneyAvailabilitySummary>(MoneyAvailabilitySummary.empty());

  factory MoneyAvailabilityService({
    PocketService? pocketService,
    SchedulerService? schedulerService,
  }) {
    if (pocketService != null || schedulerService != null) {
      return MoneyAvailabilityService._custom(
        pocketService ?? PocketService(),
        schedulerService ?? SchedulerService(),
      );
    }
    return _instance;
  }

  MoneyAvailabilityService._internal()
      : _pocketService = PocketService(),
        _schedulerService = SchedulerService();

  MoneyAvailabilityService._custom(this._pocketService, this._schedulerService);

  /// Synchronously retrieve current cached availability summary
  MoneyAvailabilitySummary get currentSummary => availabilityNotifier.value;

  /// Recalculate availability across all liquid accounts and obligations.
  ///
  /// [horizonDays]: Planning lookahead window (default: 30 days).
  /// [nextPaycheckDate]: If provided, overrides [horizonDays] with exact days until paycheck.
  /// [excludedPocketIds]: Pockets that should not contribute to liquid spending cash (e.g. locked investments).
  Future<MoneyAvailabilitySummary> recalculate({
    int horizonDays = 30,
    DateTime? nextPaycheckDate,
    Set<String> excludedPocketIds = const {},
  }) async {
    // 1. Determine effective horizon days
    int effectiveHorizonDays = horizonDays;
    if (nextPaycheckDate != null) {
      final now = DateTime.now();
      final diff = nextPaycheckDate.difference(now).inDays;
      effectiveHorizonDays = math.max(1, diff);
    }

    // 2. Load latest rules and pockets
    await _pocketService.initialize();
    await _schedulerService.loadRules();

    final allPockets = _pocketService.getAll();

    // 3. Filter eligible liquid cash pockets
    final eligiblePockets = allPockets.where((p) {
      if (excludedPocketIds.contains(p.id)) return false;
      // Liquid cash accounts: Cash, Bank checking/savings, E-Wallets
      return p.balance > 0;
    }).toList();

    final totalEligibleCash = eligiblePockets.fold<double>(
      0.0,
      (sum, p) => sum + p.balance,
    );

    // 4. Gather Subpocket Envelopes across all eligible pockets
    double totalReservedSavings = 0.0;
    double totalReservedBillEnvelopes = 0.0;
    final List<Subpocket> allBillEnvelopes = [];
    final List<AvailabilityDeductionItem> deductionItems = [];

    for (final pocket in eligiblePockets) {
      final subpockets = _pocketService.getAllSubpocketsCached(pocket.id);
      for (final sub in subpockets) {
        if (sub.balance <= 0) continue;

        if (sub.isSavingsOrGoal) {
          totalReservedSavings += sub.balance;
          deductionItems.add(
            AvailabilityDeductionItem(
              id: 'savings_${sub.id}',
              title: sub.name,
              type: sub.type == SubpocketType.goal
                  ? DeductionType.goalMilestone
                  : DeductionType.savingsReserve,
              grossAmount: sub.balance,
              effectiveDeduction: sub.balance,
              pocketName: pocket.name,
              note: 'Locked in savings envelope',
            ),
          );
        } else if (sub.isReservation) {
          totalReservedBillEnvelopes += sub.balance;
          allBillEnvelopes.add(sub);
        }
      }
    }

    // 5. Gather Upcoming Recurring Bills within horizon
    final now = DateTime.now();
    final horizonEnd = now.add(Duration(days: effectiveHorizonDays));
    final activeRules = _schedulerService.rules.where((r) {
      if (!r.isActive || r.type.toLowerCase() != 'expense') return false;
      return r.nextExecutionDate.isBefore(horizonEnd);
    }).toList();

    double grossUpcomingBills = 0.0;
    for (final rule in activeRules) {
      grossUpcomingBills += rule.amount;
    }

    // 6. Reconciliation & Deduplication (Prevent Double-Counting)
    // Map upcoming bills with reserved bill envelopes
    final Map<String, double> billsByCategory = {};
    for (final rule in activeRules) {
      final catKey = _normalizeKey(rule.category.isNotEmpty ? rule.category : rule.title);
      billsByCategory[catKey] = (billsByCategory[catKey] ?? 0.0) + rule.amount;
    }

    final Map<String, double> envelopesByCategory = {};
    for (final env in allBillEnvelopes) {
      final catKey = _normalizeKey(env.name);
      envelopesByCategory[catKey] = (envelopesByCategory[catKey] ?? 0.0) + env.balance;
    }

    // Reconcile matching categories
    double totalOverlappingDeduplication = 0.0;
    final Set<String> allCategoryKeys = {
      ...billsByCategory.keys,
      ...envelopesByCategory.keys,
    };

    double netCommittedBills = 0.0;

    for (final key in allCategoryKeys) {
      final billAmt = billsByCategory[key] ?? 0.0;
      final envAmt = envelopesByCategory[key] ?? 0.0;

      if (billAmt > 0 && envAmt > 0) {
        // Overlap detected: Both an upcoming bill AND a funded envelope exist!
        final overlap = math.min(billAmt, envAmt);
        totalOverlappingDeduplication += overlap;
        final effectiveBillDed = math.max(billAmt, envAmt);
        netCommittedBills += effectiveBillDed;

        deductionItems.add(
          AvailabilityDeductionItem(
            id: 'reconciled_$key',
            title: _capitalize(key),
            type: DeductionType.bill,
            grossAmount: billAmt,
            coveredByEnvelopeAmount: envAmt,
            effectiveDeduction: effectiveBillDed,
            note: 'Deduplicated: Rp ${overlap.toStringAsFixed(0)} covered by envelope',
          ),
        );
      } else if (billAmt > 0) {
        // Unfunded upcoming bill (must be deducted from free cash)
        netCommittedBills += billAmt;
        deductionItems.add(
          AvailabilityDeductionItem(
            id: 'bill_$key',
            title: _capitalize(key),
            type: DeductionType.bill,
            grossAmount: billAmt,
            effectiveDeduction: billAmt,
            note: 'Upcoming bill within $effectiveHorizonDays days',
          ),
        );
      } else if (envAmt > 0) {
        // Funded envelope with no upcoming bill scheduled yet
        netCommittedBills += envAmt;
        deductionItems.add(
          AvailabilityDeductionItem(
            id: 'envelope_$key',
            title: _capitalize(key),
            type: DeductionType.bill,
            grossAmount: envAmt,
            effectiveDeduction: envAmt,
            note: 'Committed bill envelope',
          ),
        );
      }
    }

    // 7. Check for Debt / Credit Card Negative balances
    double totalDebtObligations = 0.0;
    for (final pocket in allPockets) {
      if (pocket.balance < 0) {
        final debt = pocket.balance.abs();
        totalDebtObligations += debt;
        deductionItems.add(
          AvailabilityDeductionItem(
            id: 'debt_${pocket.id}',
            title: '${pocket.name} (Outstanding)',
            type: DeductionType.debtObligation,
            grossAmount: debt,
            effectiveDeduction: debt,
            pocketName: pocket.name,
            note: 'Outstanding negative balance',
          ),
        );
      }
    }

    // 8. Compute Final Safe-to-Spend
    // Safe-to-spend = Total Liquid Cash - Reserved Savings - Net Committed Bills - Debt
    final rawSafeToSpend = totalEligibleCash - totalReservedSavings - netCommittedBills - totalDebtObligations;

    // 9. Daily Spend Rate
    final safeDailyRate = rawSafeToSpend > 0 ? (rawSafeToSpend / effectiveHorizonDays) : 0.0;

    final summary = MoneyAvailabilitySummary(
      totalEligibleCash: totalEligibleCash,
      totalReservedSavings: totalReservedSavings,
      totalReservedBillEnvelopes: totalReservedBillEnvelopes,
      totalUpcomingBills: grossUpcomingBills,
      overlappingDeduplicationAmount: totalOverlappingDeduplication,
      netCommittedBills: netCommittedBills,
      totalDebtObligations: totalDebtObligations,
      safeToSpend: rawSafeToSpend,
      safeDailySpendRate: safeDailyRate,
      daysInHorizon: effectiveHorizonDays,
      deductions: deductionItems,
      calculatedAt: DateTime.now(),
    );

    availabilityNotifier.value = summary;
    return summary;
  }

  /// Instant Affordability Checker
  ///
  /// Evaluates whether an intended expense amount is safe to spend,
  /// dips into flexible buffers, or threatens committed upcoming bills.
  AffordabilityCheckResult checkAffordability(double amount, {String? pocketId}) {
    if (amount <= 0) {
      return const AffordabilityCheckResult(
        canAffordSafely: true,
        requestedAmount: 0.0,
        currentSafeToSpend: 0.0,
        remainingSafeToSpend: 0.0,
        level: AffordabilityLevel.safe,
        message: 'Enter an amount to evaluate affordability.',
      );
    }

    final summary = currentSummary;
    final currentSafe = summary.safeToSpend;
    final remaining = currentSafe - amount;

    if (remaining >= 0) {
      return AffordabilityCheckResult(
        canAffordSafely: true,
        requestedAmount: amount,
        currentSafeToSpend: currentSafe,
        remainingSafeToSpend: remaining,
        level: AffordabilityLevel.safe,
        message: 'Safe to spend! Leaves Rp ${remaining.toStringAsFixed(0)} available.',
      );
    } else {
      // Amount exceeds safe-to-spend
      final deficit = -remaining;
      final warnings = <String>[];

      // Check if it dips into savings or into bills
      if (deficit <= summary.totalReservedSavings && summary.totalReservedSavings > 0) {
        warnings.add('Dips into Rp ${deficit.toStringAsFixed(0)} of your reserved savings & goals.');
        return AffordabilityCheckResult(
          canAffordSafely: false,
          requestedAmount: amount,
          currentSafeToSpend: currentSafe,
          remainingSafeToSpend: remaining,
          level: AffordabilityLevel.caution,
          message: 'Caution: Will use Rp ${deficit.toStringAsFixed(0)} from your protected savings.',
          warnings: warnings,
        );
      } else {
        final billsAffected = deficit - summary.totalReservedSavings;
        warnings.add('Will impair Rp ${billsAffected.toStringAsFixed(0)} reserved for upcoming bills!');
        return AffordabilityCheckResult(
          canAffordSafely: false,
          requestedAmount: amount,
          currentSafeToSpend: currentSafe,
          remainingSafeToSpend: remaining,
          level: AffordabilityLevel.warning,
          message: 'Warning: Exceeds available cash! Puts upcoming bills at risk of deficit.',
          warnings: warnings,
        );
      }
    }
  }

  // --- Helper text normalizers ---

  static String _normalizeKey(String input) {
    final lower = input.toLowerCase().trim();
    if (lower.contains('listrik') || lower.contains('pln') || lower.contains('electr')) return 'electricity';
    if (lower.contains('wifi') || lower.contains('internet') || lower.contains('indihome')) return 'internet';
    if (lower.contains('rent') || lower.contains('sewa') || lower.contains('kost')) return 'rent';
    if (lower.contains('air') || lower.contains('pdam')) return 'water';
    if (lower.contains('bpjs') || lower.contains('insurance') || lower.contains('asuransi')) return 'insurance';
    if (lower.contains('phone') || lower.contains('pulsa') || lower.contains('paket data')) return 'phone_plan';
    return lower.replaceAll(RegExp(r'[^a-z0-9]'), '_');
  }

  static String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1).replaceAll('_', ' ');
  }
}
