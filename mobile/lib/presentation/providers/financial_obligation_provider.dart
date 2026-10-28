import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:peggy/data/models/calendar_activity.dart';
import 'package:peggy/data/models/cash_flow_summary.dart';
import 'package:peggy/data/models/financial_obligation.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/financial_obligation_service.dart';
import 'package:peggy/domain/services/payday_proximity_service.dart';

/// Provider managing state for the Financial Obligations Calendar & Cash-Flow Planner.
class FinancialObligationProvider extends ChangeNotifier {
  final FinancialObligationService _service;
  final PaydayProximityService _paydayService;

  DateTime _selectedDate = DateTime.now();
  DateTime _focusedMonth = DateTime.now();
  String _activeFilter = 'all'; // 'all', 'bill', 'subscription', 'salary', 'credit_card', 'deposit'
  PocketType? _pocketType;
  double? _minAmount;
  double? _maxAmount;
  String? _amountFilterLabel;
  bool _isLoading = false;

  List<FinancialObligation> _monthObligations = [];
  CashFlowSummary? _cashFlowSummary;

  final Set<String> _datesWithInflows = {};
  final Set<String> _datesWithOutflows = {};
  final Set<String> _datesWithCreditCards = {};
  final Set<String> _datesWithDeposits = {};

  FinancialObligationProvider({
    FinancialObligationService? service,
    PaydayProximityService? paydayService,
  })  : _service = service ?? FinancialObligationService(),
        _paydayService = paydayService ?? const PaydayProximityService();

  DateTime get selectedDate => _selectedDate;
  DateTime get focusedMonth => _focusedMonth;
  String get activeFilter => _activeFilter;
  PocketType? get pocketType => _pocketType;
  bool get hasPocketTypeFilter => _pocketType != null;
  double? get minAmount => _minAmount;
  double? get maxAmount => _maxAmount;
  String? get amountFilterLabel => _amountFilterLabel;
  bool get hasAmountFilter => _minAmount != null || _maxAmount != null;
  bool get isLoading => _isLoading;
  CashFlowSummary? get cashFlowSummary => _cashFlowSummary;

  /// Returns proximity countdown and cash runway details relative to today.
  PaydayProximityInfo get paydayProximityInfo {
    return _paydayService.computeProximity(
      referenceDate: DateTime.now(),
      obligations: _monthObligations,
      safeToSpend: _cashFlowSummary?.safeToSpend,
    );
  }

  /// Calculates payday proximity from an arbitrary reference date (e.g. selectedDate).
  PaydayProximityInfo computePaydayProximity({DateTime? referenceDate}) {
    return _paydayService.computeProximity(
      referenceDate: referenceDate ?? DateTime.now(),
      obligations: _monthObligations,
      safeToSpend: _cashFlowSummary?.safeToSpend,
    );
  }

  Set<String> get datesWithInflows => _datesWithInflows;
  Set<String> get datesWithOutflows => _datesWithOutflows;
  Set<String> get datesWithCreditCards => _datesWithCreditCards;
  Set<String> get datesWithDeposits => _datesWithDeposits;

  /// Returns obligations for the selected day filtered by activeFilter and amount range.
  List<FinancialObligation> get obligationsForSelectedDay {
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final dayList = _monthObligations.where((ob) => ob.dueDate == dateStr);
    return _applyFilter(dayList.toList());
  }

  /// Returns all obligations for the focused month filtered by activeFilter and amount range.
  List<FinancialObligation> get filteredMonthObligations =>
      _applyFilter(_monthObligations);

  void setAmountFilter(double? min, double? max, {String? label}) {
    _minAmount = min;
    _maxAmount = max;
    _amountFilterLabel = label;
    _recalculateMarkers();
    notifyListeners();
  }

  void clearAmountFilter() {
    _minAmount = null;
    _maxAmount = null;
    _amountFilterLabel = null;
    _recalculateMarkers();
    notifyListeners();
  }

  void setPocketTypeFilter(PocketType? type) {
    _pocketType = type;
    _recalculateMarkers();
    notifyListeners();
  }

  void clearPocketTypeFilter() {
    _pocketType = null;
    _recalculateMarkers();
    notifyListeners();
  }

  List<FinancialObligation> _applyFilter(List<FinancialObligation> list) {
    var result = list;
    if (_activeFilter != 'all') {
      result = result.where((ob) {
        switch (_activeFilter) {
          case 'bill':
            return ob.type == ObligationType.recurringBill;
          case 'subscription':
            return ob.type == ObligationType.subscription;
          case 'salary':
            return ob.type == ObligationType.salary;
          case 'credit_card':
            return ob.type == ObligationType.creditCardDue;
          case 'deposit':
            return ob.type == ObligationType.depositMaturity;
          default:
            return true;
        }
      }).toList();
    }
    if (_pocketType != null) {
      final pockets = PocketService().getAll();
      final pocketTypes = <int, PocketType>{
        for (final p in pockets)
          if (int.tryParse(p.id) != null) int.parse(p.id): p.type,
      };
      result = result.where((ob) {
        return ob.pocketId != null && pocketTypes[ob.pocketId] == _pocketType;
      }).toList();
    }
    if (_minAmount != null) {
      result = result.where((ob) => ob.amount >= _minAmount!).toList();
    }
    if (_maxAmount != null) {
      result = result.where((ob) => ob.amount <= _maxAmount!).toList();
    }
    return result;
  }

  bool hasInflowOnDate(DateTime date) {
    return _datesWithInflows.contains(DateFormat('yyyy-MM-dd').format(date));
  }

  bool hasOutflowOnDate(DateTime date) {
    return _datesWithOutflows.contains(DateFormat('yyyy-MM-dd').format(date));
  }

  bool hasCreditCardOnDate(DateTime date) {
    return _datesWithCreditCards.contains(DateFormat('yyyy-MM-dd').format(date));
  }

  bool hasDepositOnDate(DateTime date) {
    return _datesWithDeposits.contains(DateFormat('yyyy-MM-dd').format(date));
  }

  bool hasObligationOnDate(DateTime date) {
    final dStr = DateFormat('yyyy-MM-dd').format(date);
    return _datesWithInflows.contains(dStr) ||
        _datesWithOutflows.contains(dStr) ||
        _datesWithCreditCards.contains(dStr) ||
        _datesWithDeposits.contains(dStr);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // State mutations
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> initialize(String userId) async {
    _service.setExplicitUserId(userId);
    await refresh();
  }

  void selectDate(DateTime date) {
    _selectedDate = date;
    notifyListeners();
  }

  void focusMonth(DateTime month) {
    _focusedMonth = month;
    refresh();
  }

  void setFilter(String filter) {
    _activeFilter = filter;
    _recalculateMarkers();
    notifyListeners();
  }

  Future<void> refresh() async {
    _isLoading = true;
    notifyListeners();

    try {
      final list = await _service.getObligationsForMonth(_focusedMonth);
      _monthObligations = list;

      _recalculateMarkers();

      _cashFlowSummary =
          await _service.calculateCashFlowSummary(_focusedMonth);
    } catch (e) {
      if (kDebugMode) {
        print('Error refreshing FinancialObligationProvider: $e');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _recalculateMarkers() {
    _datesWithInflows.clear();
    _datesWithOutflows.clear();
    _datesWithCreditCards.clear();
    _datesWithDeposits.clear();

    final filtered = _applyFilter(_monthObligations);
    for (final ob in filtered) {
      if (ob.isCancelled || ob.isSkipped) continue;
      if (ob.type == ObligationType.creditCardDue) {
        _datesWithCreditCards.add(ob.dueDate);
      } else if (ob.type == ObligationType.depositMaturity) {
        _datesWithDeposits.add(ob.dueDate);
      } else if (ob.isInflow) {
        _datesWithInflows.add(ob.dueDate);
      } else {
        _datesWithOutflows.add(ob.dueDate);
      }
    }
  }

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
    final ob = await _service.createObligation(
      title: title,
      type: type,
      direction: direction,
      amount: amount,
      dueDate: dueDate,
      dueTime: dueTime,
      pocketId: pocketId,
      pocketName: pocketName,
      category: category,
      institutionName: institutionName,
      isEstimated: isEstimated,
      recurrenceRule: recurrenceRule,
      reminderDaysBefore: reminderDaysBefore,
      notes: notes,
    );

    await refresh();
    return ob;
  }

  /// Fulfills an obligation, creating the real transaction and updating pocket balance.
  Future<Transaction> fulfillObligation({
    required String obligationId,
    required int pocketId,
    String? pocketName,
    DateTime? settlementDate,
    double? actualAmount,
    String? notes,
  }) async {
    final tx = await _service.fulfillObligation(
      obligationId: obligationId,
      pocketId: pocketId,
      pocketName: pocketName,
      settlementDate: settlementDate,
      actualAmount: actualAmount,
      notes: notes,
    );

    await refresh();
    return tx;
  }

  Future<void> skipObligation(String id) async {
    await _service.skipObligation(id);
    await refresh();
  }

  Future<FinancialObligation> snoozeObligation(String id, DateTime newDueDate) async {
    final updated = await _service.snoozeObligation(id, newDueDate);
    await refresh();
    return updated;
  }

  Future<FinancialObligation> unsnoozeObligation(String id) async {
    final updated = await _service.unsnoozeObligation(id);
    await refresh();
    return updated;
  }

  Future<void> deleteObligation(String id, {bool deleteSeries = false}) async {
    await _service.deleteObligation(id, deleteSeries: deleteSeries);
    await refresh();
  }
}
