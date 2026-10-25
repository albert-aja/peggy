import 'dart:math' as math;
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/data/datasources/local/local_financial_obligation_repository.dart';
import 'package:peggy/data/models/calendar_activity.dart';
import 'package:peggy/data/models/cash_flow_summary.dart';
import 'package:peggy/data/models/financial_obligation.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';

/// Business-logic service for Financial Obligations and Cash-Flow Planning.
///
/// **CORE ARCHITECTURAL INVARIANT**:
/// Planned events (recurring bills, subscriptions, expected salary, credit-card due dates,
/// deposit maturity) are maintained completely separate from completed [Transaction]s.
/// They do NOT touch [Pocket] balances or count expected money as actual money until
/// explicitly fulfilled by the user.
class FinancialObligationService {
  static final FinancialObligationService _instance =
      FinancialObligationService._internal();

  final LocalFinancialObligationRepository _repo;
  final PocketService _pocketService;
  final TransactionService _txService;
  final _uuid = const Uuid();

  factory FinancialObligationService({
    LocalFinancialObligationRepository? repository,
    PocketService? pocketService,
    TransactionService? txService,
  }) {
    if (repository != null || pocketService != null || txService != null) {
      return FinancialObligationService._custom(
        repository ?? LocalFinancialObligationRepository(),
        pocketService ?? PocketService(),
        txService ?? TransactionService(),
      );
    }
    return _instance;
  }

  FinancialObligationService._internal()
      : _repo = LocalFinancialObligationRepository(),
        _pocketService = PocketService(),
        _txService = TransactionService();

  FinancialObligationService._custom(
    this._repo,
    this._pocketService,
    this._txService,
  );

  String? _explicitUserId;

  void setExplicitUserId(String? id) {
    _explicitUserId = id;
  }

  String get _activeUserId {
    if (_explicitUserId != null && _explicitUserId!.isNotEmpty) {
      return _explicitUserId!;
    }
    try {
      final session = Supabase.instance.client.auth.currentSession;
      return session?.user.id ?? 'guest_user';
    } catch (_) {
      return 'guest_user';
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Read operations
  // ─────────────────────────────────────────────────────────────────────────

  Future<List<FinancialObligation>> getObligationsForDate(DateTime date) async {
    final userId = _activeUserId;
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    return _repo.getObligationsForDate(userId, dateStr);
  }

  Future<List<FinancialObligation>> getObligationsForMonth(DateTime month) async {
    final userId = _activeUserId;
    final monthStr = DateFormat('yyyy-MM').format(month);
    return _repo.getObligationsForMonth(userId, monthStr);
  }

  Future<List<FinancialObligation>> getAllObligations() async {
    final userId = _activeUserId;
    return _repo.getAllObligations(userId);
  }

  Future<List<FinancialObligation>> getPendingObligations() async {
    final userId = _activeUserId;
    return _repo.getPendingObligations(userId);
  }

  Future<FinancialObligation?> getObligationById(String id) async {
    return _repo.getObligationById(id);
  }

  Future<Set<String>> getActiveDatesForMonth(DateTime month) async {
    final userId = _activeUserId;
    final monthStr = DateFormat('yyyy-MM').format(month);
    return _repo.getActiveDatesForMonth(userId, monthStr);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Cash-Flow Forecasting & Liquidity Planning
  // ─────────────────────────────────────────────────────────────────────────

  /// Calculates future cashflow projections for the specified [month],
  /// combining actual liquid pocket balances with upcoming scheduled obligations.
  Future<CashFlowSummary> calculateCashFlowSummary(DateTime month) async {
    // 1. Current liquid balance from verified pockets
    await _pocketService.initialize();
    final currentLiquidBalance = _pocketService.getTotalBalance();

    // 2. Fetch all obligations for this month
    final obligations = await getObligationsForMonth(month);

    double expectedInflows = 0.0;
    double expectedOutflows = 0.0;
    double fulfilledInflows = 0.0;
    double fulfilledOutflows = 0.0;

    for (final ob in obligations) {
      if (ob.isCancelled || ob.isSkipped) continue;

      if (ob.isFulfilled) {
        if (ob.isInflow) {
          fulfilledInflows += ob.amount;
        } else {
          fulfilledOutflows += ob.amount;
        }
      } else {
        if (ob.isInflow) {
          expectedInflows += ob.amount;
        } else {
          expectedOutflows += ob.amount;
        }
      }
    }

    final netProjectedCashFlow = expectedInflows - expectedOutflows;
    final projectedEndingBalance = currentLiquidBalance + netProjectedCashFlow;

    // 3. Daily timeline cash crunch detection
    final alerts = <CashCrunchAlert>[];

    // Filter to active unfulfilled obligations in the month from today onwards
    final upcomingObligations = obligations
        .where((ob) => !ob.isFulfilled && !ob.isCancelled && !ob.isSkipped)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    double runningBalance = currentLiquidBalance;
    DateTime? nextMajorInflowDate;
    double upcomingMandatoryOutflowsBeforeInflow = 0.0;

    for (final ob in upcomingObligations) {
      if (ob.isInflow) {
        runningBalance += ob.amount;
        nextMajorInflowDate ??= ob.date;
      } else {
        runningBalance -= ob.amount;
        if (nextMajorInflowDate == null) {
          upcomingMandatoryOutflowsBeforeInflow += ob.amount;
        }

        // Detect liquidity deficit
        if (runningBalance < 0) {
          final shortfall = -runningBalance;
          final dateStr = DateFormat('MMM d, yyyy').format(ob.date);
          alerts.add(
            CashCrunchAlert(
              date: ob.date,
              obligationTitle: ob.title,
              obligationAmount: ob.amount,
              projectedBalanceAtDate: runningBalance,
              shortfallAmount: shortfall,
              message:
                  'On $dateStr, "${ob.title}" will cause a cash deficit of Rp ${NumberFormat('#,##0', 'id_ID').format(shortfall.round())} before expected inflows.',
              recommendedAction:
                  'Ensure your liquid pockets have adequate buffer or consider adjusting non-essential outflows.',
            ),
          );
        }
      }
    }

    // 4. Safe-to-Spend: Liquid balance minus mandatory obligations due before next salary
    final safeToSpend = math.max(
      0.0,
      currentLiquidBalance - upcomingMandatoryOutflowsBeforeInflow,
    );

    return CashFlowSummary(
      periodMonth: month,
      currentLiquidBalance: currentLiquidBalance,
      expectedInflows: expectedInflows,
      expectedOutflows: expectedOutflows,
      fulfilledInflows: fulfilledInflows,
      fulfilledOutflows: fulfilledOutflows,
      netProjectedCashFlow: netProjectedCashFlow,
      projectedEndingBalance: projectedEndingBalance,
      safeToSpend: safeToSpend,
      cashCrunchAlerts: alerts,
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Create Obligation
  // ─────────────────────────────────────────────────────────────────────────

  /// Creates a planned financial obligation.
  ///
  /// If [recurrenceRule] is provided, pre-generates recurring occurrences
  /// up to 12 occurrences ahead or until the rule's end date.
  ///
  /// **INVARIANT**: Does NOT touch pocket balance or add to [TransactionService].
  Future<FinancialObligation> createObligation({
    required String title,
    required ObligationType type,
    ObligationDirection? direction,
    required double amount,
    required DateTime dueDate,
    String? dueTime,
    int? pocketId,
    String? pocketName,
    String category = 'general',
    String? institutionName,
    bool isEstimated = false,
    RecurrenceRule? recurrenceRule,
    int reminderDaysBefore = 1,
    String? notes,
  }) async {
    final userId = _activeUserId;
    final now = DateTime.now();
    final effectiveDirection = direction ?? type.defaultDirection;
    final primaryId = _uuid.v4();
    final seriesId = recurrenceRule != null ? _uuid.v4() : null;

    final primary = FinancialObligation(
      id: primaryId,
      userId: userId,
      title: title.trim(),
      type: type,
      direction: effectiveDirection,
      amount: amount,
      dueDate: DateFormat('yyyy-MM-dd').format(dueDate),
      dueTime: dueTime,
      pocketId: pocketId,
      pocketName: pocketName,
      category: category,
      institutionName: institutionName,
      isEstimated: isEstimated,
      recurrenceRule: recurrenceRule,
      seriesId: seriesId,
      seriesPosition: 0,
      status: ObligationStatus.pending,
      reminderDaysBefore: reminderDaysBefore,
      notes: notes,
      createdAt: now,
      updatedAt: now,
    );

    if (recurrenceRule == null) {
      await _repo.saveObligation(primary);
      return primary;
    }

    // Pre-generate recurring series occurrences
    final occurrences = <FinancialObligation>[primary];
    final maxCount = recurrenceRule.count ?? 12;
    DateTime nextDate = dueDate;

    for (int i = 1; i < maxCount; i++) {
      nextDate = _computeNextDate(nextDate, recurrenceRule);
      if (recurrenceRule.until != null) {
        final untilDate = DateTime.tryParse(recurrenceRule.until!);
        if (untilDate != null && nextDate.isAfter(untilDate)) {
          break;
        }
      }

      occurrences.add(
        FinancialObligation(
          id: _uuid.v4(),
          userId: userId,
          title: title.trim(),
          type: type,
          direction: effectiveDirection,
          amount: amount,
          dueDate: DateFormat('yyyy-MM-dd').format(nextDate),
          dueTime: dueTime,
          pocketId: pocketId,
          pocketName: pocketName,
          category: category,
          institutionName: institutionName,
          isEstimated: isEstimated,
          recurrenceRule: recurrenceRule,
          seriesId: seriesId,
          seriesPosition: i,
          status: ObligationStatus.pending,
          reminderDaysBefore: reminderDaysBefore,
          notes: notes,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    await _repo.saveAllObligations(occurrences);
    return primary;
  }

  DateTime _computeNextDate(DateTime base, RecurrenceRule rule) {
    switch (rule.freq) {
      case RecurrenceFreq.daily:
        return base.add(Duration(days: rule.interval));
      case RecurrenceFreq.weekly:
        return base.add(Duration(days: 7 * rule.interval));
      case RecurrenceFreq.monthly:
        var year = base.year;
        var month = base.month + rule.interval;
        while (month > 12) {
          year++;
          month -= 12;
        }
        final maxDay = DateTime(year, month + 1, 0).day;
        final day = math.min(base.day, maxDay);
        return DateTime(year, month, day);
      case RecurrenceFreq.yearly:
        return DateTime(base.year + rule.interval, base.month, base.day);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Fulfill Obligation -> Bridge to Real Transaction
  // ─────────────────────────────────────────────────────────────────────────

  /// Fulfills a planned obligation and creates the real [Transaction] in Peggy.
  ///
  /// This seamlessly transitions planned money into actual money:
  ///   1. Adjusts pocket balance via [TransactionService] / [PocketService].
  ///   2. Records audit trail and sync outbox item.
  ///   3. Updates obligation to `fulfilled` and links `linkedTransactionId`.
  Future<Transaction> fulfillObligation({
    required String obligationId,
    required int pocketId,
    String? pocketName,
    DateTime? settlementDate,
    double? actualAmount,
    String? notes,
  }) async {
    final ob = await _repo.getObligationById(obligationId);
    if (ob == null) {
      throw StateError('Obligation not found: $obligationId');
    }

    final effectiveAmount = actualAmount ?? ob.amount;
    final effectiveDate = settlementDate ?? DateTime.now();
    final effectiveType = ob.isInflow ? TransactionType.income : TransactionType.expense;

    final tx = Transaction(
      id: _uuid.v4(),
      userId: ob.userId,
      title: ob.title,
      amount: effectiveAmount,
      type: effectiveType,
      category: ob.category.isNotEmpty ? ob.category : 'general',
      pocketId: pocketId,
      institution: ob.institutionName,
      description: notes ?? 'Settled planned obligation: ${ob.title}',
      date: effectiveDate,
    );

    // Real ledger addition (mutates pocket balance & logs audit)
    final txId = await _txService.addTransaction(
      tx,
      reason: 'Fulfilled planned ${ob.type.label}',
    );

    // Update obligation state in SQLite
    await _repo.markFulfilled(obligationId, txId, DateTime.now());

    return tx.copyWith(id: txId);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Snooze / Skip / Cancel / Delete
  // ─────────────────────────────────────────────────────────────────────────

  /// Snoozes a scheduled occurrence to a new due date without deleting or corrupting
  /// the overarching recurring series or altering other occurrences.
  Future<FinancialObligation> snoozeObligation(String id, DateTime newDueDate) async {
    final ob = await _repo.getObligationById(id);
    if (ob == null) {
      throw StateError('Obligation not found: $id');
    }
    final newDueDateStr = DateFormat('yyyy-MM-dd').format(newDueDate);
    final updated = ob.copyWith(
      originalDueDate: ob.originalDueDate ?? ob.dueDate,
      dueDate: newDueDateStr,
      status: ObligationStatus.snoozed,
      updatedAt: DateTime.now(),
    );
    await _repo.updateObligation(updated);
    return updated;
  }

  /// Cancels snooze on an obligation and restores its original due date and pending status.
  Future<FinancialObligation> unsnoozeObligation(String id) async {
    final ob = await _repo.getObligationById(id);
    if (ob == null) {
      throw StateError('Obligation not found: $id');
    }
    final restoredDueDate = ob.originalDueDate ?? ob.dueDate;
    final updated = ob.copyWith(
      dueDate: restoredDueDate,
      originalDueDate: null,
      status: ObligationStatus.pending,
      updatedAt: DateTime.now(),
    );
    await _repo.updateObligation(updated);
    return updated;
  }

  Future<void> skipObligation(String id) async {
    final ob = await _repo.getObligationById(id);
    if (ob != null) {
      final updated = ob.copyWith(
        status: ObligationStatus.skipped,
        updatedAt: DateTime.now(),
      );
      await _repo.updateObligation(updated);
    }
  }

  Future<void> deleteObligation(String id, {bool deleteSeries = false}) async {
    final ob = await _repo.getObligationById(id);
    if (ob == null) return;

    if (deleteSeries && ob.seriesId != null) {
      await _repo.deleteSeries(ob.seriesId!);
    } else {
      await _repo.deleteObligation(id);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Predefined Templates for Frictionless Input
  // ─────────────────────────────────────────────────────────────────────────

  static final List<FinancialObligationTemplate> predefinedTemplates = [
    const FinancialObligationTemplate(
      title: 'PLN Electricity',
      type: ObligationType.recurringBill,
      direction: ObligationDirection.outflow,
      suggestedAmount: 500000.0,
      category: 'utilities',
      institutionName: 'PLN',
      isEstimated: true,
      defaultRecurrence: RecurrenceRule(freq: RecurrenceFreq.monthly),
      description: 'Monthly electricity bill or token purchase',
    ),
    const FinancialObligationTemplate(
      title: 'PDAM Water Bill',
      type: ObligationType.recurringBill,
      direction: ObligationDirection.outflow,
      suggestedAmount: 150000.0,
      category: 'utilities',
      institutionName: 'PDAM',
      isEstimated: true,
      defaultRecurrence: RecurrenceRule(freq: RecurrenceFreq.monthly),
      description: 'Monthly municipal water utility',
    ),
    const FinancialObligationTemplate(
      title: 'Indihome / WiFi',
      type: ObligationType.recurringBill,
      direction: ObligationDirection.outflow,
      suggestedAmount: 385000.0,
      category: 'utilities',
      institutionName: 'Telkom Indihome',
      isEstimated: false,
      defaultRecurrence: RecurrenceRule(freq: RecurrenceFreq.monthly),
      description: 'Home internet & fiber subscription',
    ),
    const FinancialObligationTemplate(
      title: 'Netflix Premium',
      type: ObligationType.subscription,
      direction: ObligationDirection.outflow,
      suggestedAmount: 186000.0,
      category: 'entertainment',
      institutionName: 'Netflix',
      isEstimated: false,
      defaultRecurrence: RecurrenceRule(freq: RecurrenceFreq.monthly),
      description: 'Monthly video streaming subscription',
    ),
    const FinancialObligationTemplate(
      title: 'Spotify Family / Duo',
      type: ObligationType.subscription,
      direction: ObligationDirection.outflow,
      suggestedAmount: 86900.0,
      category: 'entertainment',
      institutionName: 'Spotify',
      isEstimated: false,
      defaultRecurrence: RecurrenceRule(freq: RecurrenceFreq.monthly),
      description: 'Music streaming subscription',
    ),
    const FinancialObligationTemplate(
      title: 'Monthly Salary',
      type: ObligationType.salary,
      direction: ObligationDirection.inflow,
      suggestedAmount: 10000000.0,
      category: 'salary',
      institutionName: 'Payroll Employer',
      isEstimated: false,
      defaultRecurrence: RecurrenceRule(freq: RecurrenceFreq.monthly),
      description: 'Expected regular payroll income',
    ),
    const FinancialObligationTemplate(
      title: 'BCA Credit Card Due Date',
      type: ObligationType.creditCardDue,
      direction: ObligationDirection.outflow,
      suggestedAmount: 2500000.0,
      category: 'financial',
      institutionName: 'Bank Central Asia (BCA)',
      isEstimated: true,
      defaultRecurrence: RecurrenceRule(freq: RecurrenceFreq.monthly),
      description: 'Credit card statement billing payment',
    ),
    const FinancialObligationTemplate(
      title: 'Time Deposit (Deposito) Maturity',
      type: ObligationType.depositMaturity,
      direction: ObligationDirection.inflow,
      suggestedAmount: 25000000.0,
      category: 'savings',
      institutionName: 'Bank Deposito',
      isEstimated: false,
      defaultRecurrence: null, // Typically one-time
      description: 'Fixed term deposit capital & interest return',
    ),
  ];
}

/// Helper struct for fast-pick templates.
class FinancialObligationTemplate {
  final String title;
  final ObligationType type;
  final ObligationDirection direction;
  final double suggestedAmount;
  final String category;
  final String? institutionName;
  final bool isEstimated;
  final RecurrenceRule? defaultRecurrence;
  final String description;

  const FinancialObligationTemplate({
    required this.title,
    required this.type,
    required this.direction,
    required this.suggestedAmount,
    required this.category,
    this.institutionName,
    this.isEstimated = false,
    this.defaultRecurrence,
    required this.description,
  });
}
