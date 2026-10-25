import 'package:flutter/foundation.dart';
import 'package:peggy/data/models/activity_reminder_prefs.dart';
import 'package:peggy/data/models/calendar_activity.dart';
import 'package:peggy/domain/services/activity_service.dart';
import 'package:peggy/domain/services/activity_reminder_service.dart';

/// ChangeNotifier that drives the Calendar tab's UI state.
///
/// Holds:
///  - The selected date and focused calendar month
///  - Activities for the selected day (the agenda)
///  - Dot-marker data for the month grid
///  - Global reminder preferences
///  - Loading / error flags
class ActivityProvider extends ChangeNotifier {
  final ActivityService _activityService;
  final ActivityReminderService _reminderService;

  DateTime _selectedDate;
  DateTime _focusedMonth;
  List<CalendarActivity> _activitiesForSelectedDay = [];
  Set<String> _activeDateStrings = {};
  ActivityReminderPrefs? _reminderPrefs;
  bool _isLoading = false;
  String? _error;

  ActivityProvider({
    ActivityService? activityService,
    ActivityReminderService? reminderService,
    DateTime? initialDate,
  })  : _activityService = activityService ?? ActivityService(),
        _reminderService = reminderService ?? ActivityReminderService(),
        _selectedDate = initialDate ?? DateTime.now(),
        _focusedMonth = DateTime(
          (initialDate ?? DateTime.now()).year,
          (initialDate ?? DateTime.now()).month,
        );

  double? _minAmount;
  double? _maxAmount;
  String? _amountFilterLabel;

  // ── Getters ────────────────────────────────────────────────────────────────
  DateTime get selectedDate => _selectedDate;
  DateTime get focusedMonth => _focusedMonth;
  double? get minAmount => _minAmount;
  double? get maxAmount => _maxAmount;
  String? get amountFilterLabel => _amountFilterLabel;
  bool get hasAmountFilter => _minAmount != null || _maxAmount != null;

  List<CalendarActivity> get activitiesForSelectedDay {
    var list = _activitiesForSelectedDay;
    if (_minAmount != null) {
      list = list.where((a) => (a.budget ?? 0) >= _minAmount!).toList();
    }
    if (_maxAmount != null) {
      list = list.where((a) => (a.budget ?? 0) <= _maxAmount!).toList();
    }
    return List.unmodifiable(list);
  }

  void setAmountFilter(double? min, double? max, {String? label}) {
    _minAmount = min;
    _maxAmount = max;
    _amountFilterLabel = label;
    notifyListeners();
  }

  void clearAmountFilter() {
    _minAmount = null;
    _maxAmount = null;
    _amountFilterLabel = null;
    notifyListeners();
  }

  Set<String> get activeDateStrings => Set.unmodifiable(_activeDateStrings);
  ActivityReminderPrefs? get reminderPrefs => _reminderPrefs;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // ─────────────────────────────────────────────────────────────────────────
  // Initialization
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> initialize(String userId) async {
    _setLoading(true);
    try {
      _reminderPrefs = await _reminderService.getPrefs(userId);
      await _loadMonthData();
      await _loadDayData();
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Navigation
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> selectDate(DateTime date) async {
    _selectedDate = date;
    notifyListeners();
    await _loadDayData();
  }

  Future<void> focusMonth(DateTime month) async {
    _focusedMonth = DateTime(month.year, month.month);
    notifyListeners();
    await _loadMonthData();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Data loading
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _loadDayData() async {
    try {
      _activitiesForSelectedDay =
          await _activityService.getActivitiesForDate(_selectedDate);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> _loadMonthData() async {
    try {
      _activeDateStrings =
          await _activityService.getActiveDateStringsForMonth(_focusedMonth);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  /// Reload both month dots and the selected day's agenda.
  Future<void> refresh() async {
    await _loadMonthData();
    await _loadDayData();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Activity mutations (delegate to service, then refresh)
  // ─────────────────────────────────────────────────────────────────────────

  Future<CalendarActivity> createActivity({
    required String title,
    required DateTime date,
    String? time,
    double? budget,
    String? note,
    bool reminderEnabled = true,
  }) async {
    final prefs = _reminderPrefs;
    final activity = await _activityService.createActivity(
      title: title,
      date: date,
      time: time,
      budget: budget,
      note: note,
      reminderEnabled: reminderEnabled,
    );
    if (prefs != null) {
      await _reminderService.scheduleFollowUp(activity, prefs);
    }
    await refresh();
    return activity;
  }

  Future<List<CalendarActivity>> createRecurringSeries({
    required String title,
    required DateTime startDate,
    required RecurrenceRule rule,
    String? time,
    double? budget,
    String? note,
    bool reminderEnabled = true,
    int occurrences = 52,
  }) async {
    final prefs = _reminderPrefs;
    final activities = await _activityService.createRecurringSeries(
      title: title,
      startDate: startDate,
      rule: rule,
      time: time,
      budget: budget,
      note: note,
      reminderEnabled: reminderEnabled,
      occurrences: occurrences,
    );
    if (prefs != null) {
      for (final a in activities) {
        await _reminderService.scheduleFollowUp(a, prefs);
      }
    }
    await refresh();
    return activities;
  }

  Future<void> editActivity(
    String activityId, {
    String? title,
    DateTime? date,
    String? time,
    double? budget,
    String? note,
    bool? reminderEnabled,
  }) async {
    final prefs = _reminderPrefs;
    final updated = await _activityService.editActivity(
      activityId,
      title: title,
      date: date,
      time: time,
      budget: budget,
      note: note,
      reminderEnabled: reminderEnabled,
    );
    if (prefs != null) {
      await _reminderService.rescheduleFollowUp(updated, prefs);
    }
    await refresh();
  }

  Future<void> editThisOccurrence(
    String activityId, {
    String? title,
    DateTime? date,
    String? time,
    double? budget,
    String? note,
    bool? reminderEnabled,
  }) async {
    final prefs = _reminderPrefs;
    final updated = await _activityService.editThisOccurrence(
      activityId,
      title: title,
      date: date,
      time: time,
      budget: budget,
      note: note,
      reminderEnabled: reminderEnabled,
    );
    if (prefs != null) {
      await _reminderService.rescheduleFollowUp(updated, prefs);
    }
    await refresh();
  }

  Future<void> editFutureOccurrences(
    String activityId, {
    required String title,
    RecurrenceRule? newRule,
    String? time,
    double? budget,
    String? note,
    bool? reminderEnabled,
    int occurrences = 52,
  }) async {
    final prefs = _reminderPrefs;
    final updated = await _activityService.editFutureOccurrences(
      activityId,
      title: title,
      newRule: newRule,
      time: time,
      budget: budget,
      note: note,
      reminderEnabled: reminderEnabled,
      occurrences: occurrences,
    );
    if (prefs != null) {
      for (final a in updated) {
        await _reminderService.scheduleFollowUp(a, prefs);
      }
    }
    await refresh();
  }

  Future<void> skipOccurrence(String activityId) async {
    await _activityService.skipOccurrence(activityId);
    await _reminderService.cancelFollowUps(activityId);
    await refresh();
  }

  Future<void> cancelActivity(String activityId) async {
    await _activityService.cancelActivity(activityId);
    await _reminderService.cancelFollowUps(activityId);
    await refresh();
  }

  Future<void> cancelFutureOccurrences(String activityId) async {
    // Cancel reminders for all future occurrences first
    final activity = await _activityService.getActivityById(activityId);
    if (activity?.seriesId != null) {
      // Will be handled by the service soft-delete + individual reminder cancel
    }
    await _activityService.cancelFutureOccurrences(activityId);
    await _reminderService.cancelFollowUps(activityId);
    await refresh();
  }

  Future<void> confirmNoSpending(String activityId) async {
    await _activityService.confirmNoSpending(activityId);
    await _reminderService.cancelFollowUps(activityId);
    await refresh();
  }

  Future<void> markReviewedWithTransaction(String activityId) async {
    await _activityService.markReviewedWithTransaction(activityId);
    await _reminderService.cancelFollowUps(activityId);
    await refresh();
  }

  Future<void> associateTransaction(
    String activityId,
    String transactionId,
  ) async {
    await _activityService.addAssociatedTransaction(activityId, transactionId);
    await refresh();
  }

  Future<void> snoozeFollowUp(String activityId) async {
    final prefs = _reminderPrefs;
    final snoozeMins = prefs?.snoozeMinutes ?? 60;
    await _reminderService.snoozeForActivity(activityId, snoozeMinutes: snoozeMins);
    await refresh();
  }

  Future<void> updateReminderPrefs(
    ActivityReminderPrefs prefs,
  ) async {
    await _reminderService.savePrefs(prefs);
    _reminderPrefs = prefs;
    notifyListeners();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Helpers
  // ─────────────────────────────────────────────────────────────────────────

  bool hasActivityOnDate(DateTime date) {
    final ds =
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    return _activeDateStrings.contains(ds);
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
