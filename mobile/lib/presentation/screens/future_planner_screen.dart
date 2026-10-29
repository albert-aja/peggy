import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/purchase_plan.dart';
import 'package:peggy/data/models/simulation_scenario.dart';
import 'package:peggy/domain/models/future_projection.dart';
import 'package:peggy/domain/services/future_planner_data_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/purchase_plan_service.dart';
import 'package:peggy/presentation/screens/what_if_simulation_screen.dart';

class FuturePlannerScreen extends StatefulWidget {
  final FuturePlannerDataService? dataService;
  final PurchasePlanService? planService;
  final PocketService? pocketService;

  const FuturePlannerScreen({
    super.key,
    this.dataService,
    this.planService,
    this.pocketService,
  });

  @override
  State<FuturePlannerScreen> createState() => _FuturePlannerScreenState();
}

class _FuturePlannerScreenState extends State<FuturePlannerScreen>
    with WidgetsBindingObserver {
  late final FuturePlannerDataService _dataService;
  late final PurchasePlanService _planService;
  late final PocketService _pocketService;
  final TextEditingController _reserveController = TextEditingController();

  DateTime _targetDate = DateTime.now().add(const Duration(days: 90));
  List<Pocket> _pockets = [];
  List<PurchasePlan> _plans = [];
  final Map<String, FutureBalanceProjection> _planProjections = {};
  final Map<String, FutureBalanceProjection> _planBaselineProjections = {};
  String? _pocketId;
  SimulationScenario? _scenario;
  FutureBalanceProjection? _projection;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _dataService = widget.dataService ?? FuturePlannerDataService();
    _planService = widget.planService ?? PurchasePlanService();
    _pocketService = widget.pocketService ?? PocketService();
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _reserveController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  double get _extraReserve =>
      double.tryParse(
        _reserveController.text.replaceAll(RegExp(r'[^0-9.]'), ''),
      ) ??
      0;

  Future<void> _refresh() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      await _pocketService.initialize();
      final pockets = _pocketService
          .getAll()
          .where(
            (pocket) =>
                !pocket.isShared && pocket.currency.toUpperCase() == 'IDR',
          )
          .toList();
      final plans = await _planService.getPlans();
      final projection = await _dataService.project(
        targetDate: _targetDate,
        pocketId: _pocketId,
        reserve: _extraReserve,
        scenario: _scenario,
      );
      final planProjections = <String, FutureBalanceProjection>{};
      final planBaselineProjections = <String, FutureBalanceProjection>{};
      for (final plan in plans.where(
        (item) => item.status == PurchasePlanStatus.planned,
      )) {
        final horizon =
            plan.targetDate ?? DateTime.now().add(const Duration(days: 365));
        final planScenario = _scenario ?? plan.scenarioSnapshot;
        planProjections[plan.id] = await _dataService.project(
          targetDate: horizon.isBefore(DateTime.now())
              ? DateTime.now()
              : horizon,
          pocketId: plan.fundingPocketId,
          reserve: plan.reserveAmount,
          scenario: planScenario,
        );
        if (planScenario != null) {
          planBaselineProjections[plan.id] = await _dataService.project(
            targetDate: horizon.isBefore(DateTime.now())
                ? DateTime.now()
                : horizon,
            pocketId: plan.fundingPocketId,
            reserve: plan.reserveAmount,
          );
        }
      }
      if (!mounted) return;
      setState(() {
        _pockets = pockets;
        _plans = plans;
        _planProjections
          ..clear()
          ..addAll(planProjections);
        _planBaselineProjections
          ..clear()
          ..addAll(planBaselineProjections);
        _projection = projection;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error =
            'Could not calculate estimate. Check local financial data and try again.';
        _isLoading = false;
      });
    }
  }

  Future<void> _chooseTargetDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _targetDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (selected == null) return;
    setState(() => _targetDate = selected);
    await _refresh();
  }

  Future<void> _openSimulator() async {
    final scenario = await Navigator.of(context).push<SimulationScenario>(
      MaterialPageRoute(
        builder: (_) =>
            const WhatIfSimulationScreen(enableScenarioHandoff: true),
      ),
    );
    if (scenario == null || !mounted) return;
    setState(() => _scenario = scenario);
    await _refresh();
  }

  Future<void> _createOrEditPlan([PurchasePlan? plan]) async {
    final draft = await showDialog<_PurchasePlanDraft>(
      context: context,
      builder: (_) => _PurchasePlanDialog(plan: plan, pockets: _pockets),
    );
    if (draft == null) return;
    if (plan == null) {
      await _planService.createPlan(
        name: draft.name,
        amount: draft.amount,
        productUrl: draft.productUrl,
        targetDate: draft.targetDate,
        fundingPocketId: draft.fundingPocketId,
        reserveAmount: draft.reserveAmount,
        notes: draft.notes,
        coolingOff: draft.coolingOff,
        scenarioId: _scenario?.id,
        scenarioSnapshot: _scenario,
      );
    } else {
      final planScenario = _scenario ?? plan.scenarioSnapshot;
      final updated = plan.copyWith(
        name: draft.name,
        amount: draft.amount,
        productUrl: draft.productUrl,
        clearProductUrl: draft.productUrl == null,
        targetDate: draft.targetDate,
        clearTargetDate: draft.targetDate == null,
        fundingPocketId: draft.fundingPocketId,
        clearFundingPocketId: draft.fundingPocketId == null,
        reserveAmount: draft.reserveAmount,
        notes: draft.notes,
        clearNotes: draft.notes == null,
        scenarioId: planScenario?.id,
        clearScenarioId: planScenario == null,
        scenarioSnapshot: planScenario,
        clearScenarioSnapshot: planScenario == null,
      );
      await _planService.updatePlan(
        updated,
        restartCoolingOff: draft.coolingOff,
      );
    }
    await _refresh();
  }

  Future<void> _handlePlanAction(PurchasePlan plan, String action) async {
    switch (action) {
      case 'edit':
        await _createOrEditPlan(plan);
        return;
      case 'postpone':
        final date = await showDatePicker(
          context: context,
          initialDate:
              plan.targetDate ?? DateTime.now().add(const Duration(days: 30)),
          firstDate: DateTime.now(),
          lastDate: DateTime.now().add(const Duration(days: 3650)),
        );
        if (date != null) {
          await _planService.postponePlan(plan, targetDate: date);
        }
      case 'complete':
        await _planService.completePlan(plan);
      case 'abandon':
        await _planService.abandonPlan(plan);
      case 'disable_timer':
        await _planService.disableCoolingOff(plan);
      case 'restart_timer':
        final duration = await _chooseCoolingOffDuration();
        if (duration != null) {
          await _planService.updatePlan(plan, restartCoolingOff: duration);
        }
      default:
        return;
    }
    await _refresh();
  }

  Future<Duration?> _chooseCoolingOffDuration() async {
    return showDialog<Duration>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Start cooling-off timer'),
        children: [
          for (final item in const [
            (label: '1 hour', minutes: 60),
            (label: '24 hours', minutes: 1440),
            (label: '3 days', minutes: 4320),
            (label: '7 days', minutes: 10080),
          ])
            SimpleDialogOption(
              onPressed: () =>
                  Navigator.pop(context, Duration(minutes: item.minutes)),
              child: Text(item.label),
            ),
        ],
      ),
    );
  }

  String _money(double amount) => NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  ).format(amount);

  String _date(DateTime date) => DateFormat('d MMM yyyy').format(date);

  @override
  Widget build(BuildContext context) {
    final projection = _projection;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Future Planner'),
        actions: [
          IconButton(
            tooltip: 'Refresh estimate',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Create purchase plan',
            onPressed: () => _createOrEditPlan(),
            icon: const Icon(Icons.add_shopping_cart),
          ),
        ],
      ),
      body: _isLoading && projection == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  _sectionHeading('Future balance', 'When can I?'),
                  _projectionControls(),
                  if (_error != null) _errorBanner(_error!),
                  if (projection != null) ...[
                    _qualityBanner(projection),
                    _balanceSummary(projection),
                    _timelineChart(projection),
                    _eventList(projection),
                  ],
                  const SizedBox(height: 20),
                  _purchasePlansSection(),
                  const SizedBox(height: 16),
                  _scenarioHandoff(),
                ],
              ),
            ),
    );
  }

  Widget _sectionHeading(String title, String subtitle) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        Text(
          subtitle,
          style: Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(color: Colors.teal.shade700),
        ),
      ],
    ),
  );

  Widget _projectionControls() => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.event_outlined),
              const SizedBox(width: 10),
              const Expanded(child: Text('Estimate balance on')),
              TextButton(
                onPressed: _chooseTargetDate,
                child: Text(_date(_targetDate)),
              ),
            ],
          ),
          DropdownButtonFormField<String?>(
            initialValue: _pocketId,
            decoration: const InputDecoration(
              labelText: 'Financial scope',
              prefixIcon: Icon(Icons.account_balance_wallet_outlined),
              isDense: true,
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('All personal IDR pockets'),
              ),
              ..._pockets.map(
                (pocket) => DropdownMenuItem<String?>(
                  value: pocket.id,
                  child: Text(pocket.name, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
            onChanged: (value) {
              setState(() => _pocketId = value);
              _refresh();
            },
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _reserveController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Extra reserve to preserve',
              prefixText: 'Rp ',
              prefixIcon: Icon(Icons.savings_outlined),
              isDense: true,
            ),
            onChanged: (_) => _refresh(),
          ),
        ],
      ),
    ),
  );

  Widget _qualityBanner(FutureBalanceProjection projection) {
    final (label, color, icon) = switch (projection.dataQuality) {
      ProjectionDataQuality.personalized => (
        'Personalized estimate',
        Colors.green,
        Icons.verified_outlined,
      ),
      ProjectionDataQuality.partiallyPersonalized => (
        'Partial estimate',
        Colors.orange.shade800,
        Icons.info_outline,
      ),
      ProjectionDataQuality.illustrative => (
        'Illustrative example',
        Colors.deepOrange,
        Icons.warning_amber_rounded,
      ),
      ProjectionDataQuality.insufficient => (
        'Insufficient data',
        Colors.red,
        Icons.error_outline,
      ),
    };
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        border: Border.all(color: color.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(color: color, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          if (projection.warnings.isNotEmpty) ...[
            const SizedBox(height: 6),
            for (final warning in projection.warnings.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  warning,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (projection.warnings.length > 3)
              TextButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  builder: (context) => SafeArea(
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        Text(
                          'Estimate assumptions',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        for (final warning in projection.warnings)
                          ListTile(
                            dense: true,
                            leading: const Icon(Icons.info_outline),
                            title: Text(warning),
                          ),
                      ],
                    ),
                  ),
                ),
                child: const Text('Review all assumptions'),
              ),
          ],
        ],
      ),
    );
  }

  Widget _balanceSummary(FutureBalanceProjection projection) {
    final fmt = _money;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _metric(
                  'Starting balance',
                  fmt(projection.startingBalance),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _metric(
                  'On ${_date(projection.targetDate)}',
                  fmt(projection.expectedBalance),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _metric(
                  'Expected inflows',
                  '+${fmt(projection.expectedInflows)}',
                  color: Colors.green.shade700,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _metric(
                  'Known outflows',
                  '-${fmt(projection.expectedOutflows)}',
                  color: Colors.red.shade700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _metric(
            'Available after reserve',
            fmt(projection.availableAfterReserve),
            color: Colors.teal.shade800,
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, String value, {Color? color}) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Theme.of(
        context,
      ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.42),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: color,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    ),
  );

  Widget _timelineChart(FutureBalanceProjection projection) => Card(
    margin: const EdgeInsets.only(top: 12),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Projected balance timeline',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 130,
            width: double.infinity,
            child: CustomPaint(
              painter: _BalanceTimelinePainter(
                projection.timeline,
                Theme.of(context).colorScheme,
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _date(projection.startDate),
                style: Theme.of(context).textTheme.labelSmall,
              ),
              Text(
                _date(projection.targetDate),
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _eventList(FutureBalanceProjection projection) {
    final events = projection.events.take(6).toList();
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Events in estimate',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (events.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text('No scheduled financial events in this period.'),
              ),
            for (final event in events)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: Icon(
                  event.amount >= 0 ? Icons.south_west : Icons.north_east,
                  color: event.amount >= 0 ? Colors.green : Colors.red,
                ),
                title: Text(
                  event.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${_date(event.date)}${event.uncertain ? ' · expected' : ''}',
                ),
                trailing: Text(
                  '${event.amount >= 0 ? '+' : '-'}${_money(event.amount.abs())}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            if (projection.events.length > events.length)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    builder: (context) => SafeArea(
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Text(
                            'Projected events',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          for (final event in projection.events)
                            ListTile(
                              dense: true,
                              title: Text(event.title),
                              subtitle: Text(_date(event.date)),
                              trailing: Text(
                                '${event.amount >= 0 ? '+' : '-'}${_money(event.amount.abs())}',
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  child: Text('View all ${projection.events.length}'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _purchasePlansSection() {
    final active = _plans
        .where((plan) => plan.status == PurchasePlanStatus.planned)
        .toList();
    final history = _plans
        .where((plan) => plan.status != PurchasePlanStatus.planned)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Purchase plans',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            IconButton(
              tooltip: 'Create purchase plan',
              onPressed: () => _createOrEditPlan(),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        if (active.isEmpty)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.shopping_bag_outlined),
            title: const Text('No active plans'),
            subtitle: const Text(
              'Add a planned purchase to compare buying now or later.',
            ),
            trailing: IconButton(
              tooltip: 'Create purchase plan',
              onPressed: () => _createOrEditPlan(),
              icon: const Icon(Icons.add_circle_outline),
            ),
          ),
        for (final plan in active) _purchasePlanTile(plan),
        if (history.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text('Past plans', style: Theme.of(context).textTheme.titleSmall),
          for (final plan in history)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(plan.name),
              subtitle: Text(
                plan.status == PurchasePlanStatus.completed
                    ? 'Marked complete'
                    : 'Abandoned',
              ),
              trailing: Text(_money(plan.amount)),
            ),
        ],
      ],
    );
  }

  Widget _purchasePlanTile(PurchasePlan plan) {
    final projection = _planProjections[plan.id];
    final onDate = plan.targetDate ?? projection?.targetDate;
    final status = projection == null || onDate == null
        ? AffordabilityStatus.insufficientData
        : projection.assessPurchase(plan.amount, onDate: onDate);
    final baselineProjection = _planBaselineProjections[plan.id];
    final baselineStatus = baselineProjection == null || onDate == null
        ? null
        : baselineProjection.assessPurchase(plan.amount, onDate: onDate);
    final earliest = projection == null
        ? null
        : _earliestAffordableDate(projection, plan.amount);
    final timer = plan.activeCoolingOff;
    final now = DateTime.now();
    final remaining = timer == null || !plan.coolingOffEnabled
        ? null
        : timer.reviewAt.difference(now);
    final timeLabel = remaining == null
        ? 'Timer off'
        : remaining.isNegative || remaining.inSeconds == 0
        ? 'Ready for review'
        : 'Review in ${_durationLabel(remaining)}';
    final afterPurchase = onDate == null || projection == null
        ? null
        : _balanceOnDate(projection, onDate) - plan.amount;
    final planScenario = _scenario ?? plan.scenarioSnapshot;

    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.shopping_bag_outlined, size: 20),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    plan.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Plan actions',
                  onSelected: (action) => _handlePlanAction(plan, action),
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    const PopupMenuItem(
                      value: 'postpone',
                      child: Text('Postpone'),
                    ),
                    if (plan.coolingOffEnabled)
                      const PopupMenuItem(
                        value: 'disable_timer',
                        child: Text('Disable timer'),
                      )
                    else
                      const PopupMenuItem(
                        value: 'restart_timer',
                        child: Text('Start timer'),
                      ),
                    const PopupMenuItem(
                      value: 'complete',
                      child: Text('Mark complete'),
                    ),
                    const PopupMenuItem(
                      value: 'abandon',
                      child: Text('Abandon'),
                    ),
                  ],
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 29),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _money(plan.amount),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (plan.targetDate != null)
                    Text('Target ${_date(plan.targetDate!)}'),
                  if (afterPurchase != null)
                    Text(
                      'Estimated balance after purchase: ${_money(afterPurchase)}',
                    ),
                  Text(
                    _affordabilityText(status, earliest),
                    style: TextStyle(
                      color: _affordabilityColor(status),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (baselineProjection != null && baselineStatus != null)
                    Text(
                      'Baseline: ${_affordabilityText(baselineStatus, _earliestAffordableDate(baselineProjection, plan.amount))}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  Row(
                    children: [
                      Icon(
                        remaining == null
                            ? Icons.timer_off_outlined
                            : Icons.hourglass_bottom,
                        size: 16,
                        color: Colors.blueGrey,
                      ),
                      const SizedBox(width: 5),
                      Text(timeLabel),
                      if (plan.coolingOffEnabled &&
                          plan.isReadyForReview(now)) ...[
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () =>
                              _showReview(plan, projection, status, earliest),
                          child: const Text('Review'),
                        ),
                      ],
                    ],
                  ),
                  if (planScenario != null)
                    Text(
                      'Hypothetical: ${planScenario.name}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.teal.shade700,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  DateTime? _earliestAffordableDate(
    FutureBalanceProjection projection,
    double amount,
  ) {
    for (final point in projection.timeline) {
      if (point.balanceWithoutUncertainInflows - amount >= projection.reserve) {
        return point.date;
      }
    }
    for (final point in projection.timeline) {
      if (point.expectedBalance - amount >= projection.reserve) {
        return point.date;
      }
    }
    return null;
  }

  double _balanceOnDate(FutureBalanceProjection projection, DateTime date) {
    var balance = projection.startingBalance;
    for (final point in projection.timeline) {
      if (point.date.isAfter(date)) break;
      balance = point.expectedBalance;
    }
    return balance;
  }

  String _affordabilityText(AffordabilityStatus status, DateTime? earliest) =>
      switch (status) {
        AffordabilityStatus.affordable =>
          'Affordable under current assumptions',
        AffordabilityStatus.dependsOnExpectedIncome =>
          'Potentially affordable if expected income arrives',
        AffordabilityStatus.notAffordable =>
          earliest == null
              ? 'Not affordable within projection horizon'
              : 'Earliest estimate: ${_date(earliest)}',
        AffordabilityStatus.insufficientData =>
          'Insufficient data to determine affordability',
      };

  Color _affordabilityColor(AffordabilityStatus status) => switch (status) {
    AffordabilityStatus.affordable => Colors.green.shade700,
    AffordabilityStatus.dependsOnExpectedIncome => Colors.orange.shade800,
    AffordabilityStatus.notAffordable => Colors.red.shade700,
    AffordabilityStatus.insufficientData => Colors.blueGrey,
  };

  String _durationLabel(Duration duration) {
    if (duration.inDays > 0) {
      return '${duration.inDays}d ${duration.inHours.remainder(24)}h';
    }
    if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes.remainder(60)}m';
    }
    return '${math.max(1, duration.inMinutes)}m';
  }

  Future<void> _showReview(
    PurchasePlan plan,
    FutureBalanceProjection? projection,
    AffordabilityStatus status,
    DateTime? earliest,
  ) async {
    final purchaseDate = plan.targetDate ?? DateTime.now();
    final currentBalance = projection == null
        ? 0.0
        : _balanceOnDate(projection, DateTime.now());
    final delayedDate =
        plan.targetDate ?? earliest ?? projection?.targetDate ?? purchaseDate;
    final delayedBalance = projection == null
        ? 0.0
        : _balanceOnDate(projection, delayedDate);
    final upcomingEvents =
        projection?.events
            .where((event) => !event.date.isBefore(DateTime.now()))
            .take(3)
            .toList() ??
        const <FinancialProjectionEvent>[];
    final action = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Review ${plan.name}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Planned price: ${_money(plan.amount)}'),
              Text('Current estimate: ${_affordabilityText(status, earliest)}'),
              Text(
                'Balance if purchased now: ${_money(currentBalance - plan.amount)}',
              ),
              Text(
                'Balance if delayed: ${_money(delayedBalance - plan.amount)}',
              ),
              if (upcomingEvents.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text(
                  'Upcoming commitments',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                for (final event in upcomingEvents)
                  Text(
                    '${_date(event.date)} · ${event.title}: ${event.amount < 0 ? '-' : '+'}${_money(event.amount.abs())}',
                  ),
              ],
              if (plan.activeCoolingOff != null)
                Text('Wait ended ${_date(plan.activeCoolingOff!.reviewAt)}'),
              const SizedBox(height: 8),
              const Text(
                'This is an estimate, not a reservation. Completing a plan does not record a purchase.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'edit'),
            child: const Text('Edit'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'postpone'),
            child: const Text('Postpone'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'abandon'),
            child: const Text('Abandon'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, 'complete'),
            child: const Text('Mark complete'),
          ),
        ],
      ),
    );
    if (action != null) await _handlePlanAction(plan, action);
  }

  Widget _scenarioHandoff() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (_scenario != null)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.science_outlined),
          title: Text('Hypothetical: ${_scenario!.name}'),
          subtitle: const Text(
            'Applied to this estimate only. Saved simulator scenario unchanged.',
          ),
          trailing: IconButton(
            tooltip: 'Clear hypothetical',
            onPressed: () {
              setState(() => _scenario = null);
              _refresh();
            },
            icon: const Icon(Icons.close),
          ),
        ),
      OutlinedButton.icon(
        onPressed: _openSimulator,
        icon: const Icon(Icons.auto_graph_rounded),
        label: Text(
          _scenario == null
              ? 'Explore What-If assumptions'
              : 'Change What-If assumptions',
        ),
      ),
    ],
  );

  Widget _errorBanner(String error) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: MaterialBanner(
      content: Text(error),
      leading: const Icon(Icons.error_outline),
      actions: [TextButton(onPressed: _refresh, child: const Text('Retry'))],
    ),
  );
}

class _PurchasePlanDraft {
  final String name;
  final double amount;
  final String? productUrl;
  final DateTime? targetDate;
  final String? fundingPocketId;
  final double reserveAmount;
  final String? notes;
  final Duration? coolingOff;

  const _PurchasePlanDraft({
    required this.name,
    required this.amount,
    required this.productUrl,
    required this.targetDate,
    required this.fundingPocketId,
    required this.reserveAmount,
    required this.notes,
    required this.coolingOff,
  });
}

class _PurchasePlanDialog extends StatefulWidget {
  final PurchasePlan? plan;
  final List<Pocket> pockets;

  const _PurchasePlanDialog({required this.plan, required this.pockets});

  @override
  State<_PurchasePlanDialog> createState() => _PurchasePlanDialogState();
}

class _PurchasePlanDialogState extends State<_PurchasePlanDialog> {
  late final TextEditingController _name;
  late final TextEditingController _amount;
  late final TextEditingController _url;
  late final TextEditingController _reserve;
  late final TextEditingController _notes;
  DateTime? _targetDate;
  String? _pocketId;
  int _coolingMinutes = 0;

  @override
  void initState() {
    super.initState();
    final plan = widget.plan;
    _name = TextEditingController(text: plan?.name ?? '');
    _amount = TextEditingController(
      text: plan?.amount.toStringAsFixed(0) ?? '',
    );
    _url = TextEditingController(text: plan?.productUrl ?? '');
    _reserve = TextEditingController(
      text: plan?.reserveAmount.toStringAsFixed(0) ?? '',
    );
    _notes = TextEditingController(text: plan?.notes ?? '');
    _targetDate = plan?.targetDate;
    _pocketId = plan?.fundingPocketId;
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _url.dispose();
    _reserve.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _targetDate ?? DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (date != null) setState(() => _targetDate = date);
  }

  void _save() {
    final amount = double.tryParse(
      _amount.text.replaceAll(RegExp(r'[^0-9.]'), ''),
    );
    final reserve =
        double.tryParse(_reserve.text.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;
    if (_name.text.trim().isEmpty ||
        amount == null ||
        amount <= 0 ||
        reserve < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a name and a valid price.')),
      );
      return;
    }
    final url = _url.text.trim();
    final parsedUrl = Uri.tryParse(url);
    if (url.isNotEmpty &&
        (parsedUrl == null || !parsedUrl.hasScheme || parsedUrl.host.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid product URL or leave it blank.'),
        ),
      );
      return;
    }
    Navigator.pop(
      context,
      _PurchasePlanDraft(
        name: _name.text.trim(),
        amount: amount,
        productUrl: url.isEmpty ? null : url,
        targetDate: _targetDate,
        fundingPocketId: _pocketId,
        reserveAmount: reserve,
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        coolingOff: _coolingMinutes == 0
            ? null
            : Duration(minutes: _coolingMinutes),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.plan == null ? 'Plan a purchase' : 'Edit purchase plan'),
    content: SizedBox(
      width: 440,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Purchase name'),
            ),
            TextField(
              controller: _amount,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Estimated price',
                prefixText: 'Rp ',
              ),
            ),
            TextField(
              controller: _url,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Product URL (optional)',
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String?>(
              initialValue: _pocketId,
              decoration: const InputDecoration(
                labelText: 'Funding pocket',
                isDense: true,
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Any personal pocket'),
                ),
                ...widget.pockets.map(
                  (pocket) => DropdownMenuItem<String?>(
                    value: pocket.id,
                    child: Text(pocket.name),
                  ),
                ),
              ],
              onChanged: (value) => setState(() => _pocketId = value),
            ),
            TextField(
              controller: _reserve,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Minimum reserve to preserve',
                prefixText: 'Rp ',
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Expanded(child: Text('Target date')),
                TextButton(
                  onPressed: _pickDate,
                  child: Text(
                    _targetDate == null
                        ? 'Choose'
                        : DateFormat('d MMM yyyy').format(_targetDate!),
                  ),
                ),
                if (_targetDate != null)
                  IconButton(
                    tooltip: 'Clear target date',
                    onPressed: () => setState(() => _targetDate = null),
                    icon: const Icon(Icons.close, size: 18),
                  ),
              ],
            ),
            DropdownButtonFormField<int>(
              initialValue: _coolingMinutes,
              decoration: const InputDecoration(
                labelText: 'Cooling-off timer',
                isDense: true,
              ),
              items: const [
                DropdownMenuItem(value: 0, child: Text('Off')),
                DropdownMenuItem(value: 60, child: Text('1 hour')),
                DropdownMenuItem(value: 1440, child: Text('24 hours')),
                DropdownMenuItem(value: 4320, child: Text('3 days')),
                DropdownMenuItem(value: 10080, child: Text('7 days')),
              ],
              onChanged: (value) =>
                  setState(() => _coolingMinutes = value ?? 0),
            ),
            TextField(
              controller: _notes,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Notes (optional)'),
            ),
            const SizedBox(height: 8),
            Text(
              'A plan never reserves money or creates a transaction.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _save, child: const Text('Save plan')),
    ],
  );
}

class _BalanceTimelinePainter extends CustomPainter {
  final List<ProjectedBalancePoint> points;
  final ColorScheme colors;

  const _BalanceTimelinePainter(this.points, this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final horizontalPadding = 12.0;
    final chart = Rect.fromLTWH(
      horizontalPadding,
      8,
      size.width - horizontalPadding * 2,
      size.height - 16,
    );
    final values = points.map((point) => point.expectedBalance).toList();
    if (values.isEmpty) return;
    var minValue = values.reduce(math.min);
    var maxValue = values.reduce(math.max);
    if (minValue == maxValue) {
      minValue -= 1;
      maxValue += 1;
    }
    final zeroY =
        chart.bottom - ((0 - minValue) / (maxValue - minValue)) * chart.height;
    final axis = Paint()
      ..color = colors.outlineVariant
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(chart.left, zeroY),
      Offset(chart.right, zeroY),
      axis,
    );
    final path = Path();
    for (var index = 0; index < points.length; index++) {
      final x = points.length == 1
          ? chart.left
          : chart.left + (index / (points.length - 1)) * chart.width;
      final y =
          chart.bottom -
          ((points[index].expectedBalance - minValue) / (maxValue - minValue)) *
              chart.height;
      if (index == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = colors.primary
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    final point = points.last;
    final lastY =
        chart.bottom -
        ((point.expectedBalance - minValue) / (maxValue - minValue)) *
            chart.height;
    canvas.drawCircle(
      Offset(chart.right, lastY),
      4,
      Paint()..color = colors.primary,
    );
  }

  @override
  bool shouldRepaint(covariant _BalanceTimelinePainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.colors != colors;
}
