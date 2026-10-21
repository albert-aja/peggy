import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:peggy/data/models/calendar_activity.dart';
import 'package:peggy/data/models/cash_flow_summary.dart';
import 'package:peggy/data/models/financial_obligation.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/financial_obligation_service.dart';

/// Provider managing state for the Financial Obligations Calendar & Cash-Flow Planner.
class FinancialObligationProvider extends ChangeNotifier {
  final FinancialObligationService _service;

  DateTime _selectedDate = DateTime.now();
  DateTime _focusedMonth = DateTime.now();
  String _activeFilter = 'all'; // 'all', 'bill', 'subscription', 'salary', 'credit_card', 'deposit'
  bool _isLoading = false;

  List<FinancialObligation> _monthObligations = [];
  CashFlowSummary? _cashFlowSummary;

  final Set<String> _datesWithInflows = {};
  final Set<String> _datesWithOutflows = {};
  final Set<String> _datesWithCreditCards = {};
  final Set<String> _datesWithDeposits = {};

  FinancialObligationProvider({FinancialObligationService? service})
      : _service = service ?? FinancialObligationService();

  DateTime get selectedDate => _selectedDate;
  DateTime get focusedMonth => _focusedMonth;
  String get activeFilter => _activeFilter;
  bool get isLoading => _isLoading;
  CashFlowSummary? get cashFlowSummary => _cashFlowSummary;

  Set<String> get datesWithInflows => _datesWithInflows;
  Set<String> get datesWithOutflows => _datesWithOutflows;
  Set<String> get datesWithCreditCards => _datesWithCreditCards;
  Set<String> get datesWithDeposits => _datesWithDeposits;

  /// Returns obligations for the selected day filtered by activeFilter.
  List<FinancialObligation> get obligationsForSelectedDay {
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final dayList = _monthObligations.where((ob) => ob.dueDate == dateStr);
    return _applyFilter(dayList.toList());
  }

  /// Returns all obligations for the focused month filtered by activeFilter.
  List<FinancialObligation> get filteredMonthObligations =>
      _applyFilter(_monthObligations);

  List<FinancialObligation> _applyFilter(List<FinancialObligation> list) {
    if (_activeFilter == 'all') return list;
    return list.where((ob) {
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
    notifyListeners();
  }

  Future<void> refresh() async {
    _isLoading = true;
    notifyListeners();

    try {
      final list = await _service.getObligationsForMonth(_focusedMonth);
      _monthObligations = list;

      _datesWithInflows.clear();
      _datesWithOutflows.clear();
      _datesWithCreditCards.clear();
      _datesWithDeposits.clear();

      for (final ob in list) {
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

  Future<void> deleteObligation(String id, {bool deleteSeries = false}) async {
    await _service.deleteObligation(id, deleteSeries: deleteSeries);
    await refresh();
  }
}
