import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/bill_contract.dart';
import 'package:peggy/data/models/calendar_activity.dart';
import 'package:peggy/data/models/financial_obligation.dart';
import 'package:peggy/data/models/transaction.dart' as ledger;
import 'package:peggy/domain/services/bill_manager_service.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/presentation/screens/bill_manager_screen.dart';

BillContract contract(
  String id,
  String title, {
  double amount = 1200,
  BillState state = BillState.active,
  RecurrenceFreq freq = RecurrenceFreq.yearly,
  bool paid = false,
  DateTime? date,
}) {
  final day = date ?? DateTime.now();
  return BillContract(
    id: id,
    currency: 'IDR',
    state: state,
    occurrences: [
      FinancialObligation(
        id: id,
        userId: 'alice',
        title: title,
        type: ObligationType.subscription,
        direction: ObligationDirection.outflow,
        amount: amount,
        dueDate: billDate(day),
        seriesId: id,
        recurrenceRule: RecurrenceRule(freq: freq),
        status: paid ? ObligationStatus.fulfilled : ObligationStatus.pending,
        linkedTransactionId: paid ? 'payment' : null,
        createdAt: day,
        updatedAt: day,
      ),
    ],
    prices: [BillPrice(amount, billDate(day), day.toIso8601String())],
  );
}

class FakeBills extends BillManagerService {
  List<BillContract> bills;
  final Map<String, ledger.Transaction> payments = {};
  bool fail = false;
  String? createdTitle;
  RecurrenceRule? createdRule;
  BillState? changedState;
  double? newPrice;
  int links = 0;
  FakeBills(this.bills, {String Function()? user})
    : super(currentUserId: user ?? (() => 'alice'));
  @override
  Future<List<BillContract>> load() async {
    if (fail) throw StateError('Storage unavailable');
    return bills;
  }

  @override
  Future<Map<String, ledger.Transaction>> linkedPayments() async => payments;
  @override
  Future<void> create({
    required String title,
    required double amount,
    required DateTime dueDate,
    required ObligationType type,
    RecurrenceRule? recurrence,
    int reminderDays = 1,
  }) async {
    createdTitle = title;
    createdRule = recurrence;
    bills = [
      ...bills,
      contract('new', title, amount: amount, freq: recurrence!.freq),
    ];
  }

  @override
  Future<void> changeState(String id, BillState state) async {
    changedState = state;
    bills = bills
        .map(
          (bill) => bill.id != id
              ? bill
              : BillContract(
                  id: bill.id,
                  currency: bill.currency,
                  state: state,
                  occurrences: bill.occurrences,
                  prices: bill.prices,
                ),
        )
        .toList();
  }

  @override
  Future<void> changePrice(
    String id,
    double amount,
    DateTime effectiveDate,
  ) async {
    newPrice = amount;
  }

  @override
  Future<List<ledger.Transaction>> paymentCandidates() async => [
    ledger.Transaction(
      id: 'payment',
      title: 'Recorded internet',
      userId: 'alice',
      amount: 1250,
      type: ledger.TransactionType.expense,
      category: 'bills',
      date: DateTime.now(),
    ),
  ];
  @override
  Future<void> linkPayment(String obligationId, String transactionId) async {
    links++;
  }
}

void main() {
  Future<void> open(
    WidgetTester tester,
    FakeBills service, {
    Locale locale = const Locale('en'),
  }) async {
    tester.view.resetPhysicalSize();
    await tester.binding.setSurfaceSize(const Size(1100, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BillManagerScreen(service: service),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'summary distinguishes annualized cost, dated commitments and overdue debt',
    (tester) async {
      final service = FakeBills([
        contract('domain', 'Annual domain'),
        contract(
          'old',
          'Overdue internet',
          amount: 100,
          freq: RecurrenceFreq.monthly,
          date: DateTime.now().subtract(const Duration(days: 3)),
        ),
        contract('paused', 'Paused gym', amount: 999, state: BillState.paused),
      ]);
      await open(tester, service);
      expect(
        find.text('Monthly recurring equivalent: IDR 200'),
        findsOneWidget,
      );
      expect(
        find.text('Annual recurring equivalent: IDR 2,400'),
        findsOneWidget,
      );
      expect(find.text('Overdue: IDR 100'), findsOneWidget);
      expect(find.textContaining('Peggy never pays'), findsOneWidget);
      expect(find.text('Annual domain'), findsOneWidget);
      await tester.tap(find.text('Payment calendar'));
      await tester.pumpAndSettle();
      expect(find.byType(CalendarDatePicker), findsOneWidget);
    },
  );

  testWidgets(
    'create annual subscription validates amount and persists explicit plan',
    (tester) async {
      final service = FakeBills([]);
      await open(tester, service);
      await tester.tap(find.byTooltip('Add bill or subscription'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'Domain renewal',
      );
      await tester.enterText(find.byType(TextFormField).at(1), '-1');
      await tester.tap(find.text('Save plan'));
      await tester.pumpAndSettle();
      expect(service.createdTitle, isNull);
      expect(
        find.text('Enter a name and a finite positive amount.'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextFormField).at(1), '240000');
      await tester.tap(find.text('Monthly'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yearly').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save plan'));
      await tester.pumpAndSettle();
      expect(service.createdTitle, 'Domain renewal');
      expect(service.createdRule!.freq, RecurrenceFreq.yearly);
      expect(find.text('Domain renewal'), findsOneWidget);
      expect(
        find.text('Monthly recurring equivalent: IDR 20,000'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'contract pause asks confirmation and updates state; search filters results',
    (tester) async {
      final service = FakeBills([
        contract('domain', 'Domain'),
        contract('gym', 'Gym'),
      ]);
      await open(tester, service);
      await tester.tap(find.text('Contracts'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Domain');
      await tester.pumpAndSettle();
      expect(find.text('Gym'), findsNothing);
      await tester.tap(find.widgetWithText(ExpansionTile, 'Domain'));
      await tester.pumpAndSettle();
      expect(find.text('Price-change history'), findsOneWidget);
      await tester.tap(find.text('Pause'));
      await tester.pumpAndSettle();
      expect(service.changedState, isNull);
      expect(
        find.textContaining('does not cancel a provider contract'),
        findsOneWidget,
      );
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(service.changedState, BillState.paused);
      expect(find.textContaining('Paused •'), findsOneWidget);
      expect(
        find.text('Monthly recurring equivalent: IDR 100'),
        findsOneWidget,
      );
    },
  );

  testWidgets('price edit validates and requires save', (tester) async {
    final service = FakeBills([contract('domain', 'Domain')]);
    await open(tester, service);
    await tester.tap(find.text('Contracts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Domain'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change expected price'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '0');
    await tester.tap(find.text('Save plan'));
    await tester.pumpAndSettle();
    expect(service.newPrice, isNull);
    await tester.enterText(find.byType(TextField).last, '1800');
    await tester.tap(find.text('Save plan'));
    await tester.pumpAndSettle();
    expect(service.newPrice, 1800);
  });

  testWidgets(
    'reconciliation shows expected, actual, variance before explicit confirmation',
    (tester) async {
      final service = FakeBills([contract('domain', 'Domain')]);
      await open(tester, service);
      await tester.tap(find.byTooltip('Link recorded payment'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Recorded internet'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Expected: IDR 1,200'), findsOneWidget);
      expect(find.textContaining('Recorded: IDR 1,250'), findsOneWidget);
      expect(find.textContaining('Difference: IDR 50'), findsOneWidget);
      expect(service.links, 0);
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(service.links, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('invalidated payment is not presented as settled actual amount', (
    tester,
  ) async {
    final service = FakeBills([contract('domain', 'Domain', paid: true)]);
    service.payments['payment'] = ledger.Transaction(
      id: 'payment',
      title: 'Deleted expense',
      amount: 1250,
      type: ledger.TransactionType.expense,
      category: 'bills',
      date: DateTime.now(),
      isDeleted: true,
    );
    await open(tester, service);
    await tester.tap(find.text('Payment history'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Missing, voided or deleted payment'),
      findsOneWidget,
    );
    expect(find.textContaining('Recorded: IDR 1,250'), findsNothing);
  });

  testWidgets(
    'load error visible and retry recovers without success-shaped fallback',
    (tester) async {
      final service = FakeBills([contract('domain', 'Domain')])..fail = true;
      await open(tester, service);
      expect(find.textContaining('Storage unavailable'), findsOneWidget);
      expect(find.text('Monthly recurring equivalent: IDR 100'), findsNothing);
      service.fail = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Domain'), findsOneWidget);
    },
  );

  testWidgets('account change rejects stale screen writes', (tester) async {
    var user = 'alice';
    final service = FakeBills([contract('domain', 'Domain')], user: () => user);
    await open(tester, service);
    await tester.tap(find.text('Contracts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Domain'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pause'));
    await tester.pumpAndSettle();
    user = 'bob';
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(service.changedState, isNull);
    expect(
      find.textContaining('Account changed; reopen bills'),
      findsOneWidget,
    );
  });

  testWidgets('Indonesian manager strings render', (tester) async {
    await open(tester, FakeBills([]), locale: const Locale('id'));
    expect(find.text('Tagihan & Langganan'), findsOneWidget);
    expect(find.textContaining('Peggy tidak membayar'), findsOneWidget);
    expect(find.text('Kontrak'), findsOneWidget);
  });
}
