import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'dart:async';
import 'package:intl/intl.dart';
import 'package:peggy/data/models/bill_contract.dart';
import 'package:peggy/data/models/calendar_activity.dart';
import 'package:peggy/data/models/financial_obligation.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/bill_manager_service.dart';
import 'package:peggy/domain/services/supabase_auth_service.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';

class BillManagerScreen extends StatefulWidget {
  final BillManagerService? service;
  const BillManagerScreen({super.key, this.service});
  @override
  State<BillManagerScreen> createState() => _BillManagerScreenState();
}

class _BillManagerScreenState extends State<BillManagerScreen> {
  late final BillManagerService _service =
      widget.service ??
      BillManagerService(
        currentUserId: () =>
            SupabaseAuthService().currentUserId ?? 'guest_user',
      );
  List<BillContract> _bills = [];
  Map<String, Transaction> _payments = {};
  bool _loading = true;
  bool _mutating = false;
  String? _error;
  String _query = '';
  BillState? _state;
  DateTime? _day;
  int _tab = 0;
  int _request = 0;
  late final String _owner;
  StreamSubscription<Object?>? _authSubscription;
  AppLocalizations get l => AppLocalizations.of(context)!;
  String money(double value) =>
      'IDR ${NumberFormat('#,##0.##', Localizations.localeOf(context).toString()).format(value)}';
  String stateLabel(BillState value) => switch (value) {
    BillState.active => l.billsActive,
    BillState.paused => l.billsPaused,
    BillState.cancelled => l.billsCancelled,
    BillState.expired => l.billsExpired,
  };
  @override
  void initState() {
    super.initState();
    _owner = _service.currentUserId();
    if (widget.service == null) {
      _authSubscription = SupabaseAuthService().authStateChanges.listen((_) {
        if (mounted && _owner != _service.currentUserId()) _load();
      });
    }
    _load();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final request = ++_request;
    final user = _service.currentUserId();
    setState(() {
      _loading = true;
      _error = null;
      _bills = [];
      _payments = {};
    });
    try {
      if (user != _owner) throw StateError('Account changed; reopen bills');
      final bills = await _service.load();
      final payments = await _service.linkedPayments();
      if (!mounted || request != _request || user != _service.currentUserId()) {
        return;
      }
      setState(() {
        _bills = bills;
        _payments = payments;
      });
    } catch (error) {
      if (mounted && request == _request) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_mutating) return;
    setState(() => _mutating = true);
    try {
      if (_owner != _service.currentUserId()) {
        throw StateError('Account changed; reopen bills');
      }
      await action();
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _mutating = false);
    }
  }

  Future<void> _changeState(BillContract bill, BillState state) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${bill.template.title}: ${stateLabel(state)}'),
        content: Text(l.billsStateNotice),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.billsConfirm),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await _run(() => _service.changeState(bill.id, state));
    }
  }

  Future<void> _price(BillContract bill) async {
    final amount = await showDialog<double>(
      context: context,
      builder: (context) =>
          _BillPriceDialog(amount: bill.amountAt(DateTime.now())),
    );
    if (amount != null && mounted) {
      await _run(() => _service.changePrice(bill.id, amount, DateTime.now()));
    }
  }

  Future<void> _link(FinancialObligation ob) async {
    await _run(() async {
      final candidates = await _service.paymentCandidates();
      if (!mounted) return;
      final user = _service.currentUserId();
      final selected = await showModalBottomSheet<Transaction>(
        context: context,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * .7,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(l.billsLinkNotice),
                ),
                if (candidates.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(l.billsNoPayments),
                  ),
                Expanded(
                  child: ListView.builder(
                    itemCount: candidates.length,
                    itemBuilder: (_, index) {
                      final tx = candidates[index];
                      return ListTile(
                        title: Text(tx.title),
                        subtitle: Text(
                          '${DateFormat.yMMMd().format(tx.date)} • ${money(tx.amount)}',
                        ),
                        onTap: () => Navigator.pop(context, tx),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      if (selected == null || !mounted) return;
      if (_service.currentUserId() != user) {
        throw StateError('Account changed; reopen bills');
      }
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l.billsLinkPayment),
          content: Text(
            '${ob.title}\n${l.billsExpected}: ${money(ob.amount)}\n'
            '${l.billsActual}: ${money(selected.amount)}\n'
            '${l.billsVariance}: ${money(selected.amount - ob.amount)}\n\n${l.billsLinkNotice}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l.billsConfirm),
            ),
          ],
        ),
      );
      if (confirm == true) {
        if (_service.currentUserId() != user) {
          throw StateError('Account changed; reopen bills');
        }
        await _service.linkPayment(ob.id, selected.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final visible = _bills
        .where(
          (bill) =>
              (_state == null || bill.state == _state) &&
              bill.template.title.toLowerCase().contains(_query.toLowerCase()),
        )
        .toList();
    final allOccurrences = _bills.expand((bill) => bill.occurrences).toList();
    final upcoming =
        visible
            .expand((bill) => bill.occurrences)
            .where(
              (ob) =>
                  isUnresolvedBill(ob) &&
                  (_day == null || ob.dueDate == billDate(_day!)),
            )
            .toList()
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    final paid =
        visible
            .expand((bill) => bill.occurrences)
            .where((ob) => ob.isFulfilled)
            .toList()
          ..sort((a, b) => b.dueDate.compareTo(a.dueDate));
    final monthly = _bills.fold<double>(
      0,
      (sum, bill) => sum + bill.monthlyEquivalent(now),
    );
    final committed = allOccurrences
        .where(
          (ob) =>
              isUnresolvedBill(ob) &&
              ob.date.year == now.year &&
              ob.date.month == now.month,
        )
        .fold<double>(0, (sum, ob) => sum + ob.amount);
    final overdue = allOccurrences
        .where((ob) => ob.isOverdueAt(now))
        .fold<double>(0, (sum, ob) => sum + ob.amount);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: Colors.white,
        title: Text(l.billsTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
        actions: [
          IconButton(
            tooltip: l.billsRefresh,
            onPressed: _loading || _mutating ? null : _load,
            icon: const Icon(Icons.refresh, color: Colors.white),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l.billsAdd,
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onPressed: _mutating
            ? null
            : () async {
                final user = _service.currentUserId();
                final draft = await showModalBottomSheet<_BillDraft>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => const _BillEditor(),
                );
                if (draft != null && mounted) {
                  await _run(() async {
                    if (user != _service.currentUserId()) {
                      throw StateError('Account changed; reopen bills');
                    }
                    await _service.create(
                      title: draft.title,
                      amount: draft.amount,
                      type: draft.type,
                      dueDate: draft.date,
                      recurrence: draft.rule,
                      reminderDays: draft.reminder,
                    );
                  });
                }
              },
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!),
                  TextButton(onPressed: _load, child: Text(l.billsRetry)),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                children: [
                  Text(
                    l.billsNoAutopay,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${l.billsMonthlyEquivalent}: ${money(monthly)}',
                          ),
                          Text(
                            '${l.billsAnnualEquivalent}: ${money(monthly * 12)}',
                          ),
                          Text('${l.billsCommittedMonth}: ${money(committed)}'),
                          Text('${l.billsOverdue}: ${money(overdue)}'),
                          Text(
                            l.billsSummaryNotice,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  TextField(
                    decoration: InputDecoration(
                      labelText: l.billsSearch,
                      prefixIcon: const Icon(Icons.search),
                    ),
                    onChanged: (value) => setState(() => _query = value),
                  ),
                  DropdownButton<BillState?>(
                    value: _state,
                    isExpanded: true,
                    items: [
                      DropdownMenuItem(value: null, child: Text(l.billsAll)),
                      ...BillState.values.map(
                        (state) => DropdownMenuItem(
                          value: state,
                          child: Text(stateLabel(state)),
                        ),
                      ),
                    ],
                    onChanged: (value) => setState(() => _state = value),
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: Text(l.billsUpcoming),
                        selected: _tab == 0,
                        onSelected: (_) => setState(() => _tab = 0),
                      ),
                      ChoiceChip(
                        label: Text(l.billsContracts),
                        selected: _tab == 1,
                        onSelected: (_) => setState(() => _tab = 1),
                      ),
                      ChoiceChip(
                        label: Text(l.billsPayments),
                        selected: _tab == 2,
                        onSelected: (_) => setState(() => _tab = 2),
                      ),
                      FilterChip(
                        label: Text(l.billsCalendar),
                        selected: _day != null,
                        onSelected: (value) => setState(() {
                          _day = value ? now : null;
                          _tab = 0;
                        }),
                      ),
                    ],
                  ),
                  if (_tab == 0 && _day != null) ...[
                    CalendarDatePicker(
                      initialDate: _day!,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                      onDateChanged: (date) => setState(() => _day = date),
                    ),
                    Text(DateFormat.yMMMMd().format(_day!)),
                  ],
                  if (_tab == 0) ...[
                    if (upcoming.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(l.billsEmpty),
                      ),
                    ...upcoming.map(
                      (ob) => Card(
                        child: ListTile(
                          leading: Icon(
                            ob.type.icon,
                            color: ob.isOverdueAt(now)
                                ? Theme.of(context).colorScheme.error
                                : null,
                          ),
                          title: Text(ob.title),
                          subtitle: Text(
                            '${ob.dueDate} • ${money(ob.amount)}'
                            '${ob.isOverdueAt(now) ? ' • ${l.billsOverdue}' : ''}',
                          ),
                          trailing: IconButton(
                            tooltip: l.billsLinkPayment,
                            icon: const Icon(Icons.link),
                            onPressed: _mutating ? null : () => _link(ob),
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (_tab == 1) ...[
                    if (visible.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(l.billsEmpty),
                      ),
                    ...visible.map(
                      (bill) => Card(
                        child: ExpansionTile(
                          title: Text(bill.template.title),
                          subtitle: Text(
                            '${stateLabel(bill.state)} • ${money(bill.amountAt(now))}',
                          ),
                          children: [
                            Wrap(
                              spacing: 8,
                              children: [
                                if (bill.state == BillState.active ||
                                    bill.state == BillState.paused)
                                  TextButton(
                                    onPressed: _mutating
                                        ? null
                                        : () => _changeState(
                                            bill,
                                            bill.state == BillState.active
                                                ? BillState.paused
                                                : BillState.active,
                                          ),
                                    child: Text(
                                      bill.state == BillState.active
                                          ? l.billsPause
                                          : l.billsResume,
                                    ),
                                  ),
                                if (bill.state == BillState.active ||
                                    bill.state == BillState.paused) ...[
                                  TextButton(
                                    onPressed: _mutating
                                        ? null
                                        : () => _changeState(
                                            bill,
                                            BillState.cancelled,
                                          ),
                                    child: Text(l.billsCancelContract),
                                  ),
                                  TextButton(
                                    onPressed: _mutating
                                        ? null
                                        : () => _changeState(
                                            bill,
                                            BillState.expired,
                                          ),
                                    child: Text(l.billsExpire),
                                  ),
                                  TextButton(
                                    onPressed: _mutating
                                        ? null
                                        : () => _price(bill),
                                    child: Text(l.billsChangePrice),
                                  ),
                                ],
                              ],
                            ),
                            Text(
                              l.billsPriceHistory,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            if (bill.prices.isEmpty)
                              Padding(
                                padding: const EdgeInsets.all(8),
                                child: Text(l.billsNoPriceHistory),
                              ),
                            ...bill.prices.map(
                              (price) => ListTile(
                                dense: true,
                                title: Text(money(price.amount)),
                                subtitle: Text(price.effectiveDate),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (_tab == 2) ...[
                    if (paid.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(l.billsEmpty),
                      ),
                    ...paid.map((ob) {
                      final tx = _payments[ob.linkedTransactionId];
                      final valid =
                          tx != null &&
                          !tx.isDeleted &&
                          tx.status == 'completed' &&
                          tx.isExpense &&
                          tx.amount.isFinite &&
                          tx.amount > 0;
                      return Card(
                        child: ListTile(
                          title: Text(ob.title),
                          subtitle: Text(
                            '${ob.dueDate}\n${l.billsExpected}: ${money(ob.amount)}\n'
                            '${l.billsActual}: ${valid ? money(tx.amount) : l.billsMissingPayment}\n'
                            '${l.billsVariance}: ${valid ? money(tx.amount - ob.amount) : "-"}',
                          ),
                          isThreeLine: true,
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
    );
  }
}

class _BillDraft {
  final String title;
  final double amount;
  final DateTime date;
  final ObligationType type;
  final RecurrenceRule? rule;
  final int reminder;
  const _BillDraft(
    this.title,
    this.amount,
    this.date,
    this.type,
    this.rule,
    this.reminder,
  );
}

class _BillEditor extends StatefulWidget {
  const _BillEditor();
  @override
  State<_BillEditor> createState() => _BillEditorState();
}

class _BillEditorState extends State<_BillEditor> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _amount = TextEditingController();
  DateTime _date = DateTime.now();
  RecurrenceFreq? _frequency = RecurrenceFreq.monthly;
  ObligationType _type = ObligationType.recurringBill;
  int _reminder = 1;
  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l.billsAdd, style: Theme.of(context).textTheme.titleLarge),
                Text(l.billsNoAutopay),
                TextFormField(
                  controller: _title,
                  decoration: InputDecoration(labelText: l.billsName),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? l.billsInvalid
                      : null,
                ),
                TextFormField(
                  controller: _amount,
                  decoration: InputDecoration(labelText: '${l.amount} (IDR)'),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    final amount = double.tryParse(value ?? '');
                    return amount == null || !amount.isFinite || amount <= 0
                        ? l.billsInvalid
                        : null;
                  },
                ),
                DropdownButtonFormField<ObligationType>(
                  initialValue: _type,
                  items: [
                    DropdownMenuItem(
                      value: ObligationType.recurringBill,
                      child: Text(l.billsBill),
                    ),
                    DropdownMenuItem(
                      value: ObligationType.subscription,
                      child: Text(l.billsSubscription),
                    ),
                  ],
                  onChanged: (value) => setState(() => _type = value!),
                ),
                DropdownButtonFormField<RecurrenceFreq?>(
                  initialValue: _frequency,
                  items: [
                    DropdownMenuItem(value: null, child: Text(l.billsOnce)),
                    DropdownMenuItem(
                      value: RecurrenceFreq.weekly,
                      child: Text(l.billsWeekly),
                    ),
                    DropdownMenuItem(
                      value: RecurrenceFreq.monthly,
                      child: Text(l.billsMonthly),
                    ),
                    DropdownMenuItem(
                      value: RecurrenceFreq.yearly,
                      child: Text(l.billsYearly),
                    ),
                  ],
                  onChanged: (value) => setState(() => _frequency = value),
                ),
                ListTile(
                  title: Text(l.billsDueDate),
                  subtitle: Text(billDate(_date)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setState(() => _date = picked);
                  },
                ),
                DropdownButtonFormField<int>(
                  initialValue: _reminder,
                  decoration: InputDecoration(labelText: l.billsReminder),
                  items: [0, 1, 3, 7]
                      .map(
                        (days) => DropdownMenuItem(
                          value: days,
                          child: Text('$days ${l.billsDaysBefore}'),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _reminder = value!),
                ),
                Text(
                  l.billsReminderNotice,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () {
                    if (_form.currentState!.validate()) {
                      Navigator.pop(
                        context,
                        _BillDraft(
                          _title.text.trim(),
                          double.parse(_amount.text),
                          _date,
                          _type,
                          _frequency == null
                              ? null
                              : RecurrenceRule(freq: _frequency!),
                          _reminder,
                        ),
                      );
                    }
                  },
                  child: Text(l.billsSave),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BillPriceDialog extends StatefulWidget {
  final double amount;
  const _BillPriceDialog({required this.amount});
  @override
  State<_BillPriceDialog> createState() => _BillPriceDialogState();
}

class _BillPriceDialogState extends State<_BillPriceDialog> {
  late final _controller = TextEditingController(
    text: widget.amount.toString(),
  );
  String? _error;
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l.billsChangePrice),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l.billsPriceNotice),
          TextField(
            controller: _controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: '${l.amount} (IDR)',
              errorText: _error,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () {
            final value = double.tryParse(_controller.text);
            if (value == null || !value.isFinite || value <= 0) {
              setState(() => _error = l.billsInvalid);
              return;
            }
            Navigator.pop(context, value);
          },
          child: Text(l.billsSave),
        ),
      ],
    );
  }
}