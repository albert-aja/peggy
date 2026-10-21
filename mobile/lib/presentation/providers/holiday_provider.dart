import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:peggy/data/models/holiday_intelligence_models.dart';
import 'package:peggy/data/models/public_holiday.dart';
import 'package:peggy/domain/services/holiday_service.dart';

/// Provider managing public holiday state, Tanggal Merah detection,
/// payday-holiday alignment, and pre-holiday budget surge warnings.
class HolidayProvider extends ChangeNotifier {
  final HolidayService _service;

  DateTime _focusedMonth = DateTime.now();
  DateTime _selectedDate = DateTime.now();
  String _selectedCountryCode = 'ID';
  bool _isLoading = false;
  String? _error;

  List<PublicHoliday> _yearHolidays = [];
  List<PublicHoliday> _monthHolidays = [];
  List<PaydayHolidayAlignment> _monthAlignments = [];
  List<HolidaySurgeWarning> _monthSurgeWarnings = [];

  // Lookup map by "YYYY-MM-DD" for O(1) calendar cell styling
  final Map<String, PublicHoliday> _holidayDateMap = {};

  HolidayProvider({HolidayService? service})
      : _service = service ?? HolidayService();

  DateTime get focusedMonth => _focusedMonth;
  DateTime get selectedDate => _selectedDate;
  String get selectedCountryCode => _selectedCountryCode;
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<PublicHoliday> get yearHolidays => _yearHolidays;
  List<PublicHoliday> get monthHolidays => _monthHolidays;
  List<PaydayHolidayAlignment> get monthAlignments => _monthAlignments;
  List<HolidaySurgeWarning> get monthSurgeWarnings => _monthSurgeWarnings;

  /// Returns the holiday associated with the currently selected date, if any.
  PublicHoliday? get selectedDateHoliday {
    final key = DateFormat('yyyy-MM-dd').format(_selectedDate);
    return _holidayDateMap[key];
  }

  /// O(1) check if a given day is an official public holiday.
  bool hasHolidayOnDate(DateTime date) {
    final key = DateFormat('yyyy-MM-dd').format(date);
    return _holidayDateMap.containsKey(key);
  }

  /// Retrieves the PublicHoliday for a given date, if any.
  PublicHoliday? getHolidayOnDate(DateTime date) {
    final key = DateFormat('yyyy-MM-dd').format(date);
    return _holidayDateMap[key];
  }

  /// Tanggal Merah: True if the date is a Sunday OR an official Public Holiday.
  bool isTanggalMerah(DateTime date) {
    if (date.weekday == DateTime.sunday) return true;
    return hasHolidayOnDate(date);
  }

  /// Returns all long-weekend holidays in the focused month.
  List<PublicHoliday> get longWeekendsThisMonth {
    return _monthHolidays.where((h) => h.isLongWeekend).toList();
  }

  /// Nearest active surge warning ahead of today.
  HolidaySurgeWarning? get activeSurgeWarning {
    if (_monthSurgeWarnings.isEmpty) return null;
    return _monthSurgeWarnings.first;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Initialization & Data Loading
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> initialize({DateTime? initialMonth}) async {
    _isLoading = true;
    notifyListeners();

    _selectedCountryCode = await _service.getSelectedCountryCode();
    if (initialMonth != null) {
      _focusedMonth = initialMonth;
      _selectedDate = initialMonth;
    }

    await _loadHolidaysForYear(_focusedMonth.year);
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _loadHolidaysForYear(int year, {bool forceRefresh = false}) async {
    try {
      _error = null;
      _yearHolidays = await _service.getHolidaysForYear(
        year,
        countryCode: _selectedCountryCode,
        forceRefresh: forceRefresh,
      );

      _holidayDateMap.clear();
      for (final h in _yearHolidays) {
        _holidayDateMap[h.date] = h;
      }

      _filterMonthHolidays();
    } catch (e) {
      _error = e.toString();
    }
  }

  void _filterMonthHolidays() {
    final monthStr = _focusedMonth.month.toString().padLeft(2, '0');
    final prefix = '${_focusedMonth.year}-$monthStr-';

    _monthHolidays =
        _yearHolidays.where((h) => h.date.startsWith(prefix)).toList();

    // Compute payday alignments (default to the 25th of the month)
    final payday = DateTime(_focusedMonth.year, _focusedMonth.month, 25);
    _monthAlignments = _service.computePaydayAlignment(
      paydayDate: payday,
      monthHolidays: _monthHolidays,
    );

    // Compute pre-holiday budget surge warnings
    _monthSurgeWarnings = _service.computeSurgeWarnings(
      referenceDate: DateTime.now(),
      holidays: _monthHolidays,
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // User Actions
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> selectDate(DateTime date) async {
    _selectedDate = date;
    if (date.year != _focusedMonth.year || date.month != _focusedMonth.month) {
      await focusMonth(date);
    } else {
      notifyListeners();
    }
  }

  Future<void> focusMonth(DateTime month) async {
    final needsYearReload = month.year != _focusedMonth.year;
    _focusedMonth = month;

    if (needsYearReload) {
      _isLoading = true;
      notifyListeners();
      await _loadHolidaysForYear(month.year);
      _isLoading = false;
      notifyListeners();
    } else {
      _filterMonthHolidays();
      notifyListeners();
    }
  }

  Future<void> changeCountry(String countryCode) async {
    if (_selectedCountryCode == countryCode.toUpperCase()) return;
    _isLoading = true;
    notifyListeners();

    _selectedCountryCode = countryCode.toUpperCase();
    await _service.setSelectedCountryCode(_selectedCountryCode);
    await _loadHolidaysForYear(_focusedMonth.year, forceRefresh: true);

    _isLoading = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    _isLoading = true;
    notifyListeners();
    await _loadHolidaysForYear(_focusedMonth.year, forceRefresh: true);
    _isLoading = false;
    notifyListeners();
  }

  /// Recalculates payday alignment when user specifies a custom payday date.
  void updatePaydayDate(DateTime customPayday) {
    _monthAlignments = _service.computePaydayAlignment(
      paydayDate: customPayday,
      monthHolidays: _monthHolidays,
    );
    notifyListeners();
  }
}
