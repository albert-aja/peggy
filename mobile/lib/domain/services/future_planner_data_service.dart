import 'package:peggy/data/models/recurring_transaction.dart';
import 'package:peggy/data/models/simulation_scenario.dart';
import 'package:peggy/data/models/goal.dart';
import 'package:peggy/domain/models/future_projection.dart';
import 'package:peggy/domain/services/financial_obligation_service.dart';
import 'package:peggy/domain/services/future_balance_projection_service.dart';
import 'package:peggy/domain/services/goal_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/scheduler_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/domain/services/what_if_simulation_service.dart';

class FuturePlannerDataService {
  final PocketService _pockets;
  final FinancialObligationService _obligations;
  final SchedulerService _scheduler;
  final TransactionService _transactions;
  final WhatIfSimulationService _whatIf;
  final FutureBalanceProjectionService _projection;
  final GoalService _goals;

  FuturePlannerDataService({
    PocketService? pockets,
    FinancialObligationService? obligations,
    SchedulerService? scheduler,
    TransactionService? transactions,
    WhatIfSimulationService? whatIf,
    FutureBalanceProjectionService? projection,
    GoalService? goals,
  }) : _pockets = pockets ?? PocketService(),
       _obligations = obligations ?? FinancialObligationService(),
       _scheduler = scheduler ?? SchedulerService(),
       _transactions = transactions ?? TransactionService(),
       _whatIf = whatIf ?? WhatIfSimulationService(),
      _projection = projection ?? FutureBalanceProjectionService(),
      _goals = goals ?? GoalService();

  Future<FutureBalanceProjection> project({
    required DateTime targetDate,
    String? pocketId,
    double reserve = 0,
    SimulationScenario? scenario,
    DateTime? now,
  }) async {
    final startDate = now ?? DateTime.now();
    await _pockets.initialize();
    final personalPockets = _pockets
        .getAll()
        .where(
          (pocket) =>
              !pocket.isShared && pocket.currency.toUpperCase() == 'IDR',
        )
        .toList();
    final selected = pocketId == null
        ? personalPockets
        : personalPockets.where((pocket) => pocket.id == pocketId).toList();

    final warnings = <String>[
      'Estimate includes scheduled bills and recurring rules only; unscheduled spending and income are not projected.',
      'Existing transactions are reflected in current pocket balances and are not added again.',
      'Shared pockets and non-IDR pockets are excluded from personal balance.',
    ];
    var quality = ProjectionDataQuality.partiallyPersonalized;
    if (_pockets.isUsingIllustrativeDefaults) {
      quality = ProjectionDataQuality.illustrative;
      warnings.add(
        'Starter sample pocket balances are in use. Verify balances before relying on this estimate.',
      );
    }

    if (selected.isEmpty) {
      return _projection.calculate(
        startDate: startDate,
        targetDate: targetDate,
        startingBalance: 0,
        reserve: reserve,
        events: const [],
        dataQuality: ProjectionDataQuality.insufficient,
        warnings: [
          ...warnings,
          'No eligible personal IDR pocket is available.',
        ],
      );
    }

    final selectedIds = selected.map((pocket) => pocket.id).toSet();
    final startingBalance = selected.fold<double>(
      0,
      (sum, pocket) => sum + pocket.balance,
    );
    var protectedAllocations = 0.0;
    final goalEnvelopeNames = <String>{};
    for (final pocket in selected) {
      final subpockets = await _pockets.getSubpockets(pocket.id);
      if (_pockets.isUsingIllustrativeSubpockets(pocket.id)) {
        if (subpockets.any(
          (subpocket) => subpocket.isSavingsOrGoal && subpocket.balance > 0,
        )) {
          warnings.add(
            'Starter sample envelope allocations excluded from protected reserve.',
          );
        }
        continue;
      }
      protectedAllocations += subpockets
          .where((subpocket) => subpocket.isSavingsOrGoal)
          .fold<double>(0, (sum, subpocket) => sum + subpocket.balance);
      goalEnvelopeNames.addAll(
        subpockets
            .where((subpocket) =>
                subpocket.isSavingsOrGoal && subpocket.balance > 0)
            .map((subpocket) => _normalizeName(subpocket.name)),
      );
    }

    final storedGoals = await _goals.getStoredGoalsForProjection();
    if (storedGoals.any((goal) => goal.id.startsWith('sample-goal-'))) {
      warnings.add('Starter sample savings goals are excluded from protected reserve.');
    }
    var omittedUnassignedGoal = false;
    var omittedSharedGoal = false;
    for (final goal in storedGoals) {
      if (goal.id.startsWith('sample-goal-') ||
          goal.isShared ||
          goal.status == GoalStatus.purchased ||
          goal.allocatedAmount <= 0 ||
          goal.currency.toUpperCase() != 'IDR') {
        omittedSharedGoal = omittedSharedGoal || goal.isShared;
        continue;
      }
      final goalPocketId = goal.pocketId;
      if (goalPocketId == null || goalPocketId.isEmpty) {
        omittedUnassignedGoal = true;
        continue;
      }
      if (!selectedIds.contains(goalPocketId)) continue;
      if (goalEnvelopeNames.contains(_normalizeName(goal.title))) continue;
      protectedAllocations += goal.allocatedAmount;
    }
    if (omittedSharedGoal) {
      warnings.add('Shared goal allocations are excluded because personal ownership is unavailable.');
    }
    if (omittedUnassignedGoal) {
      warnings.add('Goal allocations without a funding pocket are omitted from protected reserve.');
    }

    await _scheduler.loadRules();
    final eventList = <FinancialProjectionEvent>[];
    final obligationKeys = <String>{};
    final allObligations = await _obligations.getAllObligations();
    for (final obligation in allObligations) {
      if (obligation.isFulfilled ||
          obligation.isSkipped ||
          obligation.isCancelled) {
        continue;
      }
      if (obligation.category.toLowerCase() == 'transfer') {
        continue;
      }
      final obligationPocketId = obligation.pocketId?.toString();
      if (!_eventMatchesScope(obligationPocketId, pocketId, selectedIds)) {
        continue;
      }
      final startDay = DateTime(startDate.year, startDate.month, startDate.day);
      final eventDate = obligation.date.isBefore(startDay)
          ? startDay
          : obligation.date;
      final event = FinancialProjectionEvent(
        id: obligation.id,
        title: obligation.title,
        date: eventDate,
        amount: obligation.isInflow ? obligation.amount : -obligation.amount,
        kind: ProjectionEventKind.obligation,
        pocketId: obligationPocketId,
        uncertain: obligation.isInflow,
        estimated: obligation.isEstimated,
      );
      eventList.add(event);
      obligationKeys.add(
        _eventKey(
          title: event.title,
          date: event.date,
          amount: event.amount,
          pocketId: event.pocketId,
        ),
      );
    }

    for (final rule in _scheduler.rules.where(
      (item) => item.isActive && item.category.toLowerCase() != 'transfer',
    )) {
      final rulePocketId = rule.pocketId?.toString();
      if (!_eventMatchesScope(rulePocketId, pocketId, selectedIds)) continue;
      for (final event in expandRecurringRule(rule, startDate, targetDate)) {
        if (obligationKeys.contains(
          _eventKey(
            title: event.title,
            date: event.date,
            amount: event.amount,
            pocketId: event.pocketId,
          ),
        )) {
          continue;
        }
        eventList.add(event);
      }
    }

    if (pocketId != null &&
        allObligations.any(
          (item) =>
              item.pocketId == null &&
              !item.isFulfilled &&
              !item.isCancelled &&
              !item.isSkipped,
        )) {
      warnings.add(
        'Unassigned obligations are omitted from single-pocket estimates.',
      );
    }

    if (scenario != null) {
      final txs = _transactions.getAllTransactions();
      final month = DateTime(startDate.year, startDate.month, 1);
      final previousMonth = DateTime(startDate.year, startDate.month - 1, 1);
      final recent = txs.where((tx) {
        final txMonth = DateTime(tx.date.year, tx.date.month, 1);
        return !tx.isDeleted &&
            !tx.isVoided &&
            (txMonth == month || txMonth == previousMonth);
      });
      final hasIncome = recent.any((tx) => tx.isIncome);
      final hasExpense = recent.any((tx) => tx.isExpense);
      if (hasIncome && hasExpense) {
        final result = await _whatIf.runSimulation(scenario: scenario);
        if (scenario.oneTimeShockAmount > 0) {
          eventList.add(
            FinancialProjectionEvent(
              id: 'scenario_${scenario.id}_shock',
              title: 'What-If: ${scenario.name} emergency expense',
              date: startDate,
              amount: -scenario.oneTimeShockAmount,
              kind: ProjectionEventKind.assumption,
              estimated: true,
            ),
          );
        }
        var monthDate = DateTime(startDate.year, startDate.month + 1, 1);
        var index = 0;
        while (!monthDate.isAfter(targetDate) && index < 120) {
          if (result.monthlyDelta != 0) {
            eventList.add(
              FinancialProjectionEvent(
                id: 'scenario_${scenario.id}_$index',
                title: 'What-If: ${scenario.name}',
                date: monthDate,
                amount: result.monthlyDelta,
                kind: ProjectionEventKind.assumption,
                uncertain: result.monthlyDelta > 0,
                estimated: true,
              ),
            );
          }
          monthDate = DateTime(monthDate.year, monthDate.month + 1, 1);
          index++;
        }
        warnings.add(
          'Includes hypothetical What-If change, applied as a monthly estimate; no scenario or ledger data was changed.',
        );
      } else {
        warnings.add(
          'What-If scenario not applied: recent income and expense history is incomplete.',
        );
      }
    }

    if (protectedAllocations > 0) {
      warnings.add(
        'Existing savings and goal envelopes are protected from purchase affordability.',
      );
    }
    return _projection.calculate(
      startDate: startDate,
      targetDate: targetDate,
      startingBalance: startingBalance,
      reserve: reserve + protectedAllocations,
      events: eventList,
      dataQuality: quality,
      warnings: warnings,
    );
  }

  static List<FinancialProjectionEvent> expandRecurringRule(
    RecurringTransaction rule,
    DateTime startDate,
    DateTime targetDate,
  ) {
    final startDay = DateTime(startDate.year, startDate.month, startDate.day);
    final targetDay = DateTime(
      targetDate.year,
      targetDate.month,
      targetDate.day,
    );
    if (!rule.isActive || targetDay.isBefore(startDay)) return const [];
    final events = <FinancialProjectionEvent>[];
    var date = rule.effectiveNextExecutionDate;
    var guard = 0;
    final overdue = DateTime(
      date.year,
      date.month,
      date.day,
    ).isBefore(startDay);
    if (overdue) {
      final isIncome = rule.type.toLowerCase() == 'income';
      events.add(
        FinancialProjectionEvent(
          id: '${rule.id}_overdue_${startDay.toIso8601String()}',
          title: rule.title,
          date: startDay,
          amount: isIncome ? rule.amount : -rule.amount,
          kind: ProjectionEventKind.recurring,
          pocketId: rule.pocketId?.toString(),
          uncertain: isIncome,
          estimated: true,
        ),
      );
    }
    while (DateTime(date.year, date.month, date.day).isBefore(startDay) &&
        guard < 4000) {
      date = rule.computeNextDate(fromDate: date);
      guard++;
    }
    guard = 0;
    while (!DateTime(date.year, date.month, date.day).isAfter(targetDay) &&
        guard < 4000) {
      final isIncome = rule.type.toLowerCase() == 'income';
      events.add(
        FinancialProjectionEvent(
          id: '${rule.id}_${date.toIso8601String()}',
          title: rule.title,
          date: date,
          amount: isIncome ? rule.amount : -rule.amount,
          kind: ProjectionEventKind.recurring,
          pocketId: rule.pocketId?.toString(),
          uncertain: isIncome,
          estimated: true,
        ),
      );
      date = rule.computeNextDate(fromDate: date);
      guard++;
    }
    return events;
  }

  bool _eventMatchesScope(
    String? eventPocketId,
    String? selectedPocketId,
    Set<String> selectedIds,
  ) {
    if (eventPocketId == null) return selectedPocketId == null;
    return selectedIds.contains(eventPocketId) &&
        (selectedPocketId == null || eventPocketId == selectedPocketId);
  }

  String _eventKey({
    required String title,
    required DateTime date,
    required double amount,
    required String? pocketId,
  }) =>
      '${title.trim().toLowerCase()}|${date.year}-${date.month}-${date.day}|'
      '${amount.toStringAsFixed(2)}|${pocketId ?? ''}';

  String _normalizeName(String value) => value.trim().toLowerCase();
}
