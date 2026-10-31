import 'package:flutter/material.dart';
import 'package:peggy/presentation/screens/bill_manager_screen.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/activity_reminder_prefs.dart';
import 'package:peggy/data/models/calendar_activity.dart';
import 'package:peggy/data/models/financial_obligation.dart';
import 'package:peggy/domain/services/supabase_auth_service.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/presentation/providers/activity_provider.dart';
import 'package:peggy/presentation/providers/financial_obligation_provider.dart';
import 'package:peggy/presentation/providers/holiday_provider.dart';
import 'package:peggy/presentation/screens/activity_detail_screen.dart';
import 'package:peggy/presentation/screens/activity_form_screen.dart';
import 'package:peggy/presentation/widgets/activity_card.dart';
import 'package:peggy/presentation/widgets/activity_followup_sheet.dart';
import 'package:peggy/presentation/widgets/add_obligation_sheet.dart';
import 'package:peggy/presentation/widgets/cash_flow_summary_card.dart';
import 'package:peggy/presentation/widgets/holiday_banner_card.dart';
import 'package:peggy/presentation/widgets/holiday_intelligence_sheet.dart';
import 'package:peggy/presentation/widgets/holiday_surge_warning_card.dart';
import 'package:peggy/presentation/widgets/obligation_card.dart';
import 'package:peggy/presentation/widgets/obligation_fulfillment_sheet.dart';
import 'package:peggy/presentation/widgets/quick_date_jump_scrubber.dart';

import 'package:peggy/core/utils/currency_amount_helper.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/widgets/amount_range_filter_sheet.dart';
import 'package:peggy/presentation/widgets/active_filters_banner.dart';
import 'package:peggy/presentation/widgets/pocket_type_filter_bar.dart';
import 'package:peggy/domain/services/financial_obligation_service.dart';
import 'package:peggy/domain/services/activity_service.dart';
import 'package:peggy/presentation/widgets/context_aware_empty_state.dart';

enum _CalendarViewMode { obligations, activities }

/// Financial Obligations Calendar & Activity Planner.
///
/// **CORE INVARIANT**:
/// Tracks recurring bills, subscriptions, expected salary, credit card due dates,
/// and deposit maturities cleanly separated from completed transactions so Peggy
/// never accidentally counts expected money as actual money.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _focusedDay;
  _CalendarViewMode _viewMode = _CalendarViewMode.obligations;

  @override
  void initState() {
    super.initState();
    _focusedDay = DateTime.now();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final authService = SupabaseAuthService();
        final userId = authService.currentUser?.id ?? 'guest_user';
        context.read<ActivityProvider>().initialize(userId);
        context.read<FinancialObligationProvider>().initialize(userId);
        context.read<HolidayProvider>().initialize(initialMonth: _focusedDay);
      }
    });
  }

  void _onDaySelected(DateTime selectedDay, DateTime focusedDay) {
    setState(() => _focusedDay = focusedDay);
    context.read<ActivityProvider>().selectDate(selectedDay);
    context.read<FinancialObligationProvider>().selectDate(selectedDay);
    context.read<HolidayProvider>().selectDate(selectedDay);
  }

  void _onPageChanged(DateTime focusedDay) {
    setState(() => _focusedDay = focusedDay);
    context.read<ActivityProvider>().focusMonth(focusedDay);
    context.read<FinancialObligationProvider>().focusMonth(focusedDay);
    context.read<HolidayProvider>().focusMonth(focusedDay);
  }

  void _jumpToDate(DateTime date) {
    setState(() => _focusedDay = date);
    context.read<ActivityProvider>().selectDate(date);
    context.read<ActivityProvider>().focusMonth(date);
    context.read<FinancialObligationProvider>().selectDate(date);
    context.read<FinancialObligationProvider>().focusMonth(date);
    context.read<HolidayProvider>().selectDate(date);
    context.read<HolidayProvider>().focusMonth(date);
  }

  void _goToToday() {
    _jumpToDate(DateTime.now());
  }

  Future<void> _openPlanActivity([DateTime? date]) async {
    final provider = context.read<ActivityProvider>();
    final targetDate = date ?? provider.selectedDate;

    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ActivityFormScreen(initialDate: targetDate),
      ),
    );
  }

  Future<void> _openPlanObligation([DateTime? date]) async {
    final provider = context.read<FinancialObligationProvider>();
    final targetDate = date ?? provider.selectedDate;
    await AddObligationSheet.show(context, initialDate: targetDate);
  }

  void _openReminderSettings() {
    final provider = context.read<ActivityProvider>();
    final prefs =
        provider.reminderPrefs ?? ActivityReminderPrefs.defaultsFor('user');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _ReminderSettingsSheet(
        initialPrefs: prefs,
        onSave: (updated) => provider.updateReminderPrefs(updated),
      ),
    );
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      context.read<ActivityProvider>().refresh(),
      context.read<FinancialObligationProvider>().refresh(),
      context.read<HolidayProvider>().refresh(),
    ]);
  }

  Future<void> _openAmountRangeSheet() async {
    final obligationProv = context.read<FinancialObligationProvider>();
    final themeProv = context.read<ThemeProvider>();
    final result = await AmountRangeFilterSheet.show(
      context,
      initialMin: obligationProv.minAmount,
      initialMax: obligationProv.maxAmount,
      initialLabel: obligationProv.amountFilterLabel,
      currencyCode: themeProv.currency,
    );

    if (result != null && mounted) {
      if (result.isCleared) {
        context.read<FinancialObligationProvider>().clearAmountFilter();
        context.read<ActivityProvider>().clearAmountFilter();
      } else {
        context.read<FinancialObligationProvider>().setAmountFilter(
          result.minAmount,
          result.maxAmount,
          label: result.label,
        );
        context.read<ActivityProvider>().setAmountFilter(
          result.minAmount,
          result.maxAmount,
          label: result.label,
        );
      }
    }
  }

  int _activeCalendarFilterCount(
    FinancialObligationProvider obligationProvider,
    ActivityProvider activityProvider,
  ) {
    var count = activityProvider.hasAmountFilter ? 1 : 0;
    if (_viewMode == _CalendarViewMode.obligations) {
      if (obligationProvider.activeFilter != 'all') count++;
      if (obligationProvider.hasPocketTypeFilter) count++;
      if (obligationProvider.hasAmountFilter &&
          !activityProvider.hasAmountFilter) {
        count++;
      }
    }
    return count;
  }

  void _clearCalendarFilters() {
    context.read<FinancialObligationProvider>()
      ..setFilter('all')
      ..clearPocketTypeFilter()
      ..clearAmountFilter();
    context.read<ActivityProvider>().clearAmountFilter();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final activityProv = context.watch<ActivityProvider>();
    final obligationProv = context.watch<FinancialObligationProvider>();
    final holidayProv = context.watch<HolidayProvider>();

    final selectedDate = obligationProv.selectedDate;
    final isTodaySelected = isSameDay(selectedDate, DateTime.now());
    final selectedHoliday = holidayProv.selectedDateHoliday;

    // Obligations data
    final obligations = obligationProv.obligationsForSelectedDay;

    // Activities data
    final activities = activityProv.activitiesForSelectedDay;
    final untimedActivities = activities
        .where((a) => a.activityTime == null)
        .toList();
    final timedActivities =
        activities.where((a) => a.activityTime != null).toList()..sort(
          (a, b) => (a.activityTime ?? '').compareTo(b.activityTime ?? ''),
        );

    final pendingReviewCount = activities
        .where((a) => a.status == ActivityStatus.awaitingReview)
        .length;
    final activeFilterCount = _activeCalendarFilterCount(
      obligationProv,
      activityProv,
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _viewMode == _CalendarViewMode.obligations
                  ? 'Financial Calendar'
                  : (l10n?.calendar ?? 'Activity Calendar'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
            ),
            Text(
              _viewMode == _CalendarViewMode.obligations
                  ? 'Obligations & Cash Flow'
                  : 'Planned Activities & Notes',
              style: TextStyle(
                fontSize: 11,
                color: Colors.white.withValues(alpha: 0.75),
              ),
            ),
          ],
        ),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: l10n?.billsTitle,
            icon: const Icon(Icons.receipt_long, color: Colors.white),
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute<void>(
                builder: (_) => const BillManagerScreen()));
              if (context.mounted) await context.read<FinancialObligationProvider>().refresh();
            },
          ),
          // Holiday & Calendar Intelligence Hub
          IconButton(
            icon: const Icon(
              Icons.celebration_outlined,
              color: Color(0xFFFCA5A5),
            ),
            tooltip: 'Holiday & Tanggal Merah Intelligence',
            onPressed: () => HolidayIntelligenceSheet.show(context),
          ),
          // Jump to Today
          if (!isTodaySelected)
            TextButton.icon(
              onPressed: _goToToday,
              icon: const Icon(Icons.today, size: 16, color: Colors.white),
              label: const Text(
                'Today',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          // Reminder preferences
          IconButton(
            icon: const Icon(Icons.tune_outlined, color: Colors.white),
            tooltip: 'Reminder Settings',
            onPressed: _openReminderSettings,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (_viewMode == _CalendarViewMode.obligations) {
            _openPlanObligation(selectedDate);
          } else {
            _openPlanActivity(selectedDate);
          }
        },
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: const Icon(Icons.add, size: 20),
        label: Text(
          _viewMode == _CalendarViewMode.obligations
              ? 'Plan Obligation'
              : 'Plan Activity',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _refreshAll,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Mode Selector Pill (Obligations vs Activities)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: SegmentedButton<_CalendarViewMode>(
                  segments: const [
                    ButtonSegment<_CalendarViewMode>(
                      value: _CalendarViewMode.obligations,
                      icon: Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 16,
                      ),
                      label: Text(
                        'Financial Obligations',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    ButtonSegment<_CalendarViewMode>(
                      value: _CalendarViewMode.activities,
                      icon: Icon(Icons.event_note_outlined, size: 16),
                      label: Text(
                        'Activities',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  selected: {_viewMode},
                  onSelectionChanged: (set) {
                    if (set.isNotEmpty) {
                      setState(() => _viewMode = set.first);
                    }
                  },
                ),
              ),
            ),

            if (activeFilterCount > 0)
              SliverPersistentHeader(
                pinned: true,
                delegate: _ActiveFilterBannerDelegate(
                  child: Material(
                    color: theme.scaffoldBackgroundColor,
                    child: ActiveFiltersBanner(
                      count: activeFilterCount,
                      onReset: _clearCalendarFilters,
                    ),
                  ),
                ),
              ),

            // Cash-Flow Forecast Summary Card (Shown in Obligations mode)
            if (_viewMode == _CalendarViewMode.obligations)
              SliverToBoxAdapter(
                child: CashFlowSummaryCard(
                  summary: obligationProv.cashFlowSummary,
                  isLoading: obligationProv.isLoading,
                ),
              ),

            // Quick Date Jump & Calendar Scrubber Bar
            SliverToBoxAdapter(
              child: QuickDateJumpScrubber(
                focusedDay: _focusedDay,
                selectedDay: selectedDate,
                onDateJump: _jumpToDate,
                proximityInfo: obligationProv.paydayProximityInfo,
                safeToSpend: obligationProv.cashFlowSummary?.safeToSpend,
              ),
            ),

            // Calendar Monthly Grid
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E2A2F) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? Colors.transparent : AppColors.cardBorder,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: isDark ? 0.3 : 0.04,
                      ),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: TableCalendar<CalendarActivity>(
                  firstDay: DateTime.utc(2020, 1, 1),
                  lastDay: DateTime.utc(2035, 12, 31),
                  focusedDay: _focusedDay,
                  selectedDayPredicate: (day) => isSameDay(selectedDate, day),
                  holidayPredicate: (day) => holidayProv.hasHolidayOnDate(day),
                  onDaySelected: _onDaySelected,
                  onPageChanged: _onPageChanged,
                  calendarStyle: CalendarStyle(
                    selectedDecoration: const BoxDecoration(
                      color: AppColors.primaryNavy,
                      shape: BoxShape.circle,
                    ),
                    selectedTextStyle: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    todayDecoration: BoxDecoration(
                      color: AppColors.primaryBlue.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primaryBlue, width: 1.5),
                    ),
                    todayTextStyle: const TextStyle(
                      color: AppColors.primaryNavy,
                      fontWeight: FontWeight.bold,
                    ),
                    weekendTextStyle: TextStyle(
                      color: isDark ? Colors.grey[400] : Colors.grey[700],
                    ),
                    holidayTextStyle: const TextStyle(
                      color: Color(0xFFDC2626), // Tanggal Merah red label
                      fontWeight: FontWeight.bold,
                    ),
                    holidayDecoration: BoxDecoration(
                      color: const Color(0xFFDC2626).withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    outsideDaysVisible: false,
                    markersMaxCount: 0, // We use custom markerBuilder below
                  ),
                  headerStyle: HeaderStyle(
                    formatButtonVisible: false,
                    titleCentered: true,
                    titleTextStyle: theme.textTheme.titleMedium!.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : AppColors.primaryNavy,
                    ),
                    leftChevronIcon: Icon(
                      Icons.chevron_left,
                      color: isDark ? Colors.white : AppColors.primaryNavy,
                    ),
                    rightChevronIcon: Icon(
                      Icons.chevron_right,
                      color: isDark ? Colors.white : AppColors.primaryNavy,
                    ),
                  ),
                  calendarBuilders: CalendarBuilders(
                    defaultBuilder: (context, day, focusedDay) {
                      final isHoliday = holidayProv.hasHolidayOnDate(day);
                      final isSunday = day.weekday == DateTime.sunday;
                      if (isHoliday || isSunday) {
                        return Center(
                          child: Container(
                            width: 36,
                            height: 36,
                            alignment: Alignment.center,
                            decoration: isHoliday
                                ? BoxDecoration(
                                    color: const Color(
                                      0xFFDC2626,
                                    ).withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                  )
                                : null,
                            child: Text(
                              '${day.day}',
                              style: const TextStyle(
                                color: Color(0xFFDC2626), // Red "Tanggal Merah"
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        );
                      }
                      return null;
                    },
                    holidayBuilder: (context, day, focusedDay) {
                      return Center(
                        child: Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFFDC2626,
                            ).withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${day.day}',
                            style: const TextStyle(
                              color: Color(0xFFDC2626), // Red "Tanggal Merah"
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      );
                    },
                    markerBuilder: (context, day, events) {
                      final hasInflow = obligationProv.hasInflowOnDate(day);
                      final hasOutflow = obligationProv.hasOutflowOnDate(day);
                      final hasCC = obligationProv.hasCreditCardOnDate(day);
                      final hasDep = obligationProv.hasDepositOnDate(day);
                      final hasAct = activityProv.hasActivityOnDate(day);
                      final hasHoliday = holidayProv.hasHolidayOnDate(day);

                      if (!hasInflow &&
                          !hasOutflow &&
                          !hasCC &&
                          !hasDep &&
                          !hasAct &&
                          !hasHoliday) {
                        return null;
                      }

                      return Positioned(
                        bottom: 3,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (hasHoliday)
                              const _CalendarMarkerDot(
                                color: Color(0xFFDC2626),
                              ), // Red Holiday Dot
                            if (hasInflow)
                              const _CalendarMarkerDot(
                                color: Color(0xFF10B981),
                              ), // Emerald
                            if (hasOutflow)
                              const _CalendarMarkerDot(
                                color: Color(0xFFEF4444),
                              ), // Red
                            if (hasCC)
                              const _CalendarMarkerDot(
                                color: Color(0xFFF59E0B),
                              ), // Amber
                            if (hasDep)
                              const _CalendarMarkerDot(
                                color: Color(0xFF06B6D4),
                              ), // Cyan
                            if (hasAct &&
                                _viewMode == _CalendarViewMode.activities)
                              const _CalendarMarkerDot(
                                color: Color(0xFF94A3B8),
                              ), // Slate
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

            // Monthly Holidays Quick Strip
            if (holidayProv.monthHolidays.isNotEmpty)
              SliverToBoxAdapter(
                child: _buildMonthlyHolidaysStrip(context, holidayProv, isDark),
              ),

            // If selected day is a holiday, show prominent HolidayBannerCard
            if (selectedHoliday != null)
              SliverToBoxAdapter(
                child: HolidayBannerCard(
                  holiday: selectedHoliday,
                  onTap: () {
                    HolidayIntelligenceSheet.show(
                      context,
                      initialHoliday: selectedHoliday,
                    );
                  },
                ),
              ),

            // Pre-Holiday Budget Surge Warning banner (if active and no holiday selected)
            if (selectedHoliday == null &&
                holidayProv.activeSurgeWarning != null)
              SliverToBoxAdapter(
                child: HolidaySurgeWarningCard(
                  warning: holidayProv.activeSurgeWarning!,
                  onPlanBuffer: () {
                    HolidayIntelligenceSheet.show(
                      context,
                      initialHoliday: holidayProv.activeSurgeWarning!.holiday,
                    );
                  },
                ),
              ),

            // Pending review banner for activities (if in activities mode)
            if (_viewMode == _CalendarViewMode.activities &&
                pendingReviewCount > 0)
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6A817).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFE6A817).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.hourglass_bottom_outlined,
                        color: Color(0xFFE6A817),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '$pendingReviewCount activity follow-up(s) awaiting your review today.',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Filter chips (Obligations mode)
            if (_viewMode == _CalendarViewMode.obligations)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                  child: SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _FilterChipItem(
                          label: 'All',
                          selected: obligationProv.activeFilter == 'all',
                          onSelected: () => obligationProv.setFilter('all'),
                        ),
                        const SizedBox(width: 8),
                        _FilterChipItem(
                          label: '⚡ Bills',
                          selected: obligationProv.activeFilter == 'bill',
                          onSelected: () => obligationProv.setFilter('bill'),
                        ),
                        const SizedBox(width: 8),
                        _FilterChipItem(
                          label: '🍿 Subscriptions',
                          selected:
                              obligationProv.activeFilter == 'subscription',
                          onSelected: () =>
                              obligationProv.setFilter('subscription'),
                        ),
                        const SizedBox(width: 8),
                        _FilterChipItem(
                          label: '💼 Salary & Inflow',
                          selected: obligationProv.activeFilter == 'salary',
                          onSelected: () => obligationProv.setFilter('salary'),
                        ),
                        const SizedBox(width: 8),
                        _FilterChipItem(
                          label: '💳 Credit Cards',
                          selected:
                              obligationProv.activeFilter == 'credit_card',
                          onSelected: () =>
                              obligationProv.setFilter('credit_card'),
                        ),
                        const SizedBox(width: 8),
                        _FilterChipItem(
                          label: '🏦 Deposits',
                          selected: obligationProv.activeFilter == 'deposit',
                          onSelected: () => obligationProv.setFilter('deposit'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Amount Range Filter & Preset Chips Strip (Handles all currencies)
            SliverToBoxAdapter(child: _buildAmountFilterStrip(context, isDark)),

            // Pocket Type Filter Bar
            if (_viewMode == _CalendarViewMode.obligations)
              SliverToBoxAdapter(
                child: PocketTypeFilterBar(
                  selected: obligationProv.pocketType,
                  onChanged: (type) => context.read<FinancialObligationProvider>().setPocketTypeFilter(type),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                ),
              ),

            // Agenda Header for Selected Day
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isTodaySelected
                              ? (_viewMode == _CalendarViewMode.obligations
                                    ? 'Today\'s Obligations'
                                    : 'Today\'s Agenda')
                              : DateFormat('EEEE, MMM d').format(selectedDate),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          _viewMode == _CalendarViewMode.obligations
                              ? '${obligations.length} obligation${obligations.length == 1 ? '' : 's'} scheduled${obligationProv.hasAmountFilter ? ' (${obligationProv.amountFilterLabel ?? "filtered"})' : ''}'
                              : '${activities.length} planned activity${activities.length == 1 ? '' : 'ies'}${activityProv.hasAmountFilter ? ' (${activityProv.amountFilterLabel ?? "filtered"})' : ''}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // ── Agenda Content: Obligations View ──
            if (_viewMode == _CalendarViewMode.obligations) ...[
              if (obligations.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildEmptyObligations(context, isDark, selectedDate),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final ob = obligations[index];
                    return ObligationCard(
                      obligation: ob,
                      onSettle: () async {
                        final fulfilled = await ObligationFulfillmentSheet.show(
                          context,
                          ob,
                        );
                        if (fulfilled == true) {
                          obligationProv.refresh();
                        }
                      },
                      onSkip: () => obligationProv.skipObligation(ob.id),
                      onSnooze: () =>
                          _handleSnoozeObligation(context, ob, obligationProv),
                      onUnsnooze: () async {
                        await obligationProv.unsnoozeObligation(ob.id);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Snooze cancelled. Restored to original due date.',
                              ),
                            ),
                          );
                        }
                      },
                      onDelete: () => obligationProv.deleteObligation(ob.id),
                    );
                  }, childCount: obligations.length),
                ),
            ]
            // ── Agenda Content: Activities View ──
            else ...[
              if (activities.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildEmptyState(context, isDark, selectedDate),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final allItems = [
                        if (untimedActivities.isNotEmpty) ...[
                          _SectionHeader(
                            title: 'All-Day / Untimed',
                            count: untimedActivities.length,
                          ),
                          ...untimedActivities,
                        ],
                        if (timedActivities.isNotEmpty) ...[
                          _SectionHeader(
                            title: 'Scheduled Time',
                            count: timedActivities.length,
                          ),
                          ...timedActivities,
                        ],
                      ];

                      final item = allItems[index];

                      if (item is _SectionHeader) {
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                          child: Row(
                            children: [
                              Text(
                                item.title,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey[600],
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.grey.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${item.count}',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.grey[600],
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      final activity = item as CalendarActivity;
                      return ActivityCard(
                        activity: activity,
                        onTap: () {
                          if (activity.status ==
                              ActivityStatus.awaitingReview) {
                            ActivityFollowupSheet.show(context, activity);
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    ActivityDetailScreen(activity: activity),
                              ),
                            );
                          }
                        },
                        onSkip: () => activityProv.skipOccurrence(activity.id),
                      );
                    },
                    childCount:
                        (untimedActivities.isNotEmpty
                            ? 1 + untimedActivities.length
                            : 0) +
                        (timedActivities.isNotEmpty
                            ? 1 + timedActivities.length
                            : 0),
                  ),
                ),
            ],

            // Bottom padding for FloatingActionButton
            const SliverToBoxAdapter(child: SizedBox(height: 84)),
          ],
        ),
      ),
    );
  }

  Widget _buildAmountFilterStrip(BuildContext context, bool isDark) {
    final theme = Theme.of(context);
    final themeProv = context.watch<ThemeProvider>();
    final obligationProv = context.watch<FinancialObligationProvider>();
    final currency = themeProv.currency;
    final presets = CurrencyAmountHelper.getPresetRanges(currency);

    final hasAmountFilter = obligationProv.hasAmountFilter;
    final activeLabel = obligationProv.amountFilterLabel ?? 'Amount Range';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
      child: SizedBox(
        height: 34,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            // Amount Range button with Slider / Tune icon
            InkWell(
              key: const ValueKey('calendar_amount_range_button'),
              onTap: _openAmountRangeSheet,
              borderRadius: BorderRadius.circular(16),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: hasAmountFilter
                      ? theme.primaryColor
                      : (isDark ? Colors.grey[850] : Colors.grey[200]),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: hasAmountFilter
                        ? theme.primaryColor
                        : Colors.grey.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.tune,
                      size: 14,
                      color: hasAmountFilter
                          ? Colors.white
                          : (isDark ? Colors.grey[300] : Colors.grey[800]),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      activeLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: hasAmountFilter
                            ? FontWeight.bold
                            : FontWeight.w500,
                        color: hasAmountFilter
                            ? Colors.white
                            : (isDark ? Colors.grey[300] : Colors.grey[800]),
                      ),
                    ),
                    if (hasAmountFilter) ...[
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: () {
                          context
                              .read<FinancialObligationProvider>()
                              .clearAmountFilter();
                          context.read<ActivityProvider>().clearAmountFilter();
                        },
                        child: const Icon(
                          Icons.close,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Dynamic Preset Chips based on currency (< Rp 50.000, 50k-250k, 250k-1M, > 1M)
            ...presets.map((preset) {
              final isSelected =
                  obligationProv.minAmount == preset.min &&
                  obligationProv.maxAmount == preset.max;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ActionChip(
                  key: ValueKey('calendar_preset_${preset.shortLabel}'),
                  label: Text(
                    preset.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.w500,
                      color: isSelected
                          ? Colors.white
                          : (isDark ? Colors.grey[300] : Colors.black87),
                    ),
                  ),
                  backgroundColor: isSelected
                      ? theme.primaryColor
                      : (isDark ? Colors.grey[850] : Colors.grey[100]),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isSelected
                          ? theme.primaryColor
                          : Colors.grey.withValues(alpha: 0.25),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 0,
                  ),
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    if (isSelected) {
                      context
                          .read<FinancialObligationProvider>()
                          .clearAmountFilter();
                      context.read<ActivityProvider>().clearAmountFilter();
                    } else {
                      context
                          .read<FinancialObligationProvider>()
                          .setAmountFilter(
                            preset.min,
                            preset.max,
                            label: preset.shortLabel,
                          );
                      context.read<ActivityProvider>().setAmountFilter(
                        preset.min,
                        preset.max,
                        label: preset.shortLabel,
                      );
                    }
                  },
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthlyHolidaysStrip(
    BuildContext context,
    HolidayProvider holidayProv,
    bool isDark,
  ) {
    final holidays = holidayProv.monthHolidays;
    return Container(
      height: 38,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: holidays.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final h = holidays[index];
          final isSelected = isSameDay(holidayProv.selectedDate, h.dateTime);
          return ActionChip(
            avatar: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: isSelected ? Colors.white : const Color(0xFFDC2626),
                shape: BoxShape.circle,
              ),
            ),
            label: Text(
              '${DateFormat('d MMM').format(h.dateTime)} • ${h.localName}${h.isLongWeekend ? ' 🌴' : ''}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected
                    ? Colors.white
                    : (isDark ? Colors.grey[200] : const Color(0xFF991B1B)),
              ),
            ),
            backgroundColor: isSelected
                ? const Color(0xFFDC2626)
                : (isDark ? const Color(0xFF2D1515) : const Color(0xFFFEF2F2)),
            side: BorderSide(
              color: isSelected
                  ? const Color(0xFFDC2626)
                  : const Color(0xFFEF4444).withValues(alpha: 0.35),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            onPressed: () {
              _onDaySelected(h.dateTime, h.dateTime);
            },
          );
        },
      ),
    );
  }

  Future<void> _handleSnoozeObligation(
    BuildContext context,
    FinancialObligation obligation,
    FinancialObligationProvider obligationProv,
  ) async {
    final now = DateTime.now();
    final obDate = obligation.date;
    final base = obDate.isBefore(now) ? now : obDate;

    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.snooze,
                        color: Colors.amber,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Snooze "${obligation.title}"',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Currently due: ${DateFormat('MMM dd, yyyy').format(obligation.date)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.calendar_today, size: 20),
                  title: const Text('Snooze 1 Day'),
                  subtitle: Text(
                    'Postpone to ${DateFormat('EEEE, MMM dd').format(base.add(const Duration(days: 1)))}',
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await obligationProv.snoozeObligation(
                      obligation.id,
                      base.add(const Duration(days: 1)),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Snoozed "${obligation.title}" to ${DateFormat('MMM dd').format(base.add(const Duration(days: 1)))}',
                          ),
                          backgroundColor: Colors.amber[800],
                        ),
                      );
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.calendar_view_week, size: 20),
                  title: const Text('Snooze 3 Days'),
                  subtitle: Text(
                    'Postpone to ${DateFormat('EEEE, MMM dd').format(base.add(const Duration(days: 3)))}',
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await obligationProv.snoozeObligation(
                      obligation.id,
                      base.add(const Duration(days: 3)),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Snoozed "${obligation.title}" to ${DateFormat('MMM dd').format(base.add(const Duration(days: 3)))}',
                          ),
                          backgroundColor: Colors.amber[800],
                        ),
                      );
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.date_range, size: 20),
                  title: const Text('Snooze 1 Week'),
                  subtitle: Text(
                    'Postpone to ${DateFormat('EEEE, MMM dd').format(base.add(const Duration(days: 7)))}',
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await obligationProv.snoozeObligation(
                      obligation.id,
                      base.add(const Duration(days: 7)),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Snoozed "${obligation.title}" to ${DateFormat('MMM dd').format(base.add(const Duration(days: 7)))}',
                          ),
                          backgroundColor: Colors.amber[800],
                        ),
                      );
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.edit_calendar, size: 20),
                  title: const Text('Pick Specific Date...'),
                  subtitle: const Text('Choose a postponement date'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: base.add(const Duration(days: 1)),
                      firstDate: now,
                      lastDate: now.add(const Duration(days: 365)),
                    );
                    if (picked != null) {
                      await obligationProv.snoozeObligation(
                        obligation.id,
                        picked,
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Snoozed "${obligation.title}" to ${DateFormat('MMM dd').format(picked)}',
                            ),
                            backgroundColor: Colors.amber[800],
                          ),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _expandObligationsHorizon(DateTime selectedDate) async {
    final obligationProv = context.read<FinancialObligationProvider>();
    final currentMonthList = obligationProv.filteredMonthObligations;

    // 1. Look for subsequent obligations in the current month
    final futureInMonth = currentMonthList
        .where((ob) {
          final dt = DateTime.tryParse(ob.dueDate);
          return dt != null &&
              (dt.isAfter(selectedDate) ||
                  (dt.year == selectedDate.year &&
                      dt.month == selectedDate.month &&
                      dt.day > selectedDate.day));
        })
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    if (futureInMonth.isNotEmpty) {
      final target = DateTime.parse(futureInMonth.first.dueDate);
      _jumpToDate(target);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Horizon expanded: Jumped to obligation on ${DateFormat('MMM d').format(target)}',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
      return;
    }

    // 2. Scan across all obligations from service
    final all = await FinancialObligationService().getAllObligations();
    final futureAll = all
        .where((ob) {
          final dt = DateTime.tryParse(ob.dueDate);
          return dt != null && dt.isAfter(selectedDate);
        })
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    if (futureAll.isNotEmpty) {
      final target = DateTime.parse(futureAll.first.dueDate);
      _jumpToDate(target);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Horizon expanded: Jumped to next obligation on ${DateFormat('MMM d, yyyy').format(target)}',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
      return;
    }

    // 3. Fallback: if obligations exist earlier in current month, jump to earliest
    if (currentMonthList.isNotEmpty) {
      final sorted = List.of(currentMonthList)
        ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
      final target = DateTime.parse(sorted.first.dueDate);
      _jumpToDate(target);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Horizon expanded: Jumped to active date on ${DateFormat('MMM d').format(target)}',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
      return;
    }

    // 4. Advance calendar to the 1st of next month
    final nextMonth = DateTime(selectedDate.year, selectedDate.month + 1, 1);
    _jumpToDate(nextMonth);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Horizon expanded: Advanced to ${DateFormat('MMMM yyyy').format(nextMonth)}',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _expandActivitiesHorizon(DateTime selectedDate) async {
    final activityProv = context.read<ActivityProvider>();

    // 1. Look for subsequent activities in the current month using activeDateStrings
    final dates = activityProv.activeDateStrings.toList()..sort();
    final futureDates = dates.where((d) {
      final dt = DateTime.tryParse(d);
      return dt != null &&
          (dt.isAfter(selectedDate) ||
              (dt.year == selectedDate.year &&
                  dt.month == selectedDate.month &&
                  dt.day > selectedDate.day));
    }).toList();

    if (futureDates.isNotEmpty) {
      final target = DateTime.parse(futureDates.first);
      _jumpToDate(target);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Horizon expanded: Jumped to activity on ${DateFormat('MMM d').format(target)}',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
      return;
    }

    // 2. Scan next month for activities
    final nextMonth = DateTime(selectedDate.year, selectedDate.month + 1, 1);
    final nextMonthActivities =
        await ActivityService().getActivitiesForMonth(nextMonth);
    if (nextMonthActivities.isNotEmpty) {
      final sorted = List.of(nextMonthActivities)
        ..sort((a, b) => a.date.compareTo(b.date));
      final target = sorted.first.date;
      _jumpToDate(target);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Horizon expanded: Jumped to next activity on ${DateFormat('MMM d, yyyy').format(target)}',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
      return;
    }

    // 3. Advance calendar to next month
    _jumpToDate(nextMonth);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Horizon expanded: Advanced to ${DateFormat('MMMM yyyy').format(nextMonth)}',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Widget _buildEmptyObligations(
    BuildContext context,
    bool isDark,
    DateTime selectedDate,
  ) {
    return ContextAwareEmptyState.inactiveCalendar(
      key: const ValueKey('calendar_empty_obligations_state'),
      eventTypeLabel: 'obligations',
      dateDescription: DateFormat('MMM d').format(selectedDate),
      primaryButtonKey: const ValueKey('calendar_expand_obligations_horizon_button'),
      onExpandHorizon: () => _expandObligationsHorizon(selectedDate),
      secondaryButtonKey: const ValueKey('calendar_plan_obligation_button'),
      onPlanEvent: () => _openPlanObligation(selectedDate),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    bool isDark,
    DateTime selectedDate,
  ) {
    return ContextAwareEmptyState.inactiveCalendar(
      key: const ValueKey('calendar_empty_activities_state'),
      eventTypeLabel: 'activities',
      dateDescription: DateFormat('MMM d').format(selectedDate),
      primaryButtonKey: const ValueKey('calendar_expand_activities_horizon_button'),
      onExpandHorizon: () => _expandActivitiesHorizon(selectedDate),
      secondaryButtonKey: const ValueKey('calendar_plan_activity_button'),
      onPlanEvent: () => _openPlanActivity(selectedDate),
    );
  }
}

class _CalendarMarkerDot extends StatelessWidget {
  final Color color;
  const _CalendarMarkerDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 1),
      width: 5,
      height: 5,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _ActiveFilterBannerDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;

  const _ActiveFilterBannerDelegate({required this.child});

  @override
  double get minExtent => 56;

  @override
  double get maxExtent => 56;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => child;

  @override
  bool shouldRebuild(_ActiveFilterBannerDelegate oldDelegate) =>
      oldDelegate.child != child;
}

class _FilterChipItem extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          color: selected ? Colors.white : null,
        ),
      ),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: AppColors.primaryNavy,
      checkmarkColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _SectionHeader {
  final String title;
  final int count;
  const _SectionHeader({required this.title, required this.count});
}

/// Modal sheet for user-configurable reminder preferences.
class _ReminderSettingsSheet extends StatefulWidget {
  final ActivityReminderPrefs initialPrefs;
  final ValueChanged<ActivityReminderPrefs> onSave;

  const _ReminderSettingsSheet({
    required this.initialPrefs,
    required this.onSave,
  });

  @override
  State<_ReminderSettingsSheet> createState() => _ReminderSettingsSheetState();
}

class _ReminderSettingsSheetState extends State<_ReminderSettingsSheet> {
  late bool _remindersEnabled;
  late int _untimedHour;
  late int _untimedMinute;
  late String _timedStrategy;
  late int _fixedDelayMinutes;
  late int _snoozeMinutes;

  @override
  void initState() {
    super.initState();
    final p = widget.initialPrefs;
    _remindersEnabled = p.remindersEnabled;
    _untimedHour = p.untimedFollowupHour;
    _untimedMinute = p.untimedFollowupMinute;
    _timedStrategy = p.timedDelayStrategy;
    _fixedDelayMinutes = p.timedFixedDelayMinutes;
    _snoozeMinutes = p.snoozeMinutes;
  }

  void _save() {
    final updated = widget.initialPrefs.copyWith(
      remindersEnabled: _remindersEnabled,
      untimedFollowupHour: _untimedHour,
      untimedFollowupMinute: _untimedMinute,
      timedDelayStrategy: _timedStrategy,
      timedFixedDelayMinutes: _fixedDelayMinutes,
      snoozeMinutes: _snoozeMinutes,
      updatedAt: DateTime.now(),
    );
    widget.onSave(updated);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final hourStr = _untimedHour.toString().padLeft(2, '0');
    final minStr = _untimedMinute.toString().padLeft(2, '0');

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2A2F) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Reminder Preferences',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Master toggle
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Activity Follow-up Reminders'),
            subtitle: const Text(
              'Master switch for all post-activity reminders',
            ),
            value: _remindersEnabled,
            activeThumbColor: AppColors.accent,
            onChanged: (val) => setState(() => _remindersEnabled = val),
          ),
          const Divider(),

          // Untimed activities follow-up time
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Untimed Events Follow-up'),
            subtitle: Text('Fires next morning at $hourStr:$minStr'),
            trailing: OutlinedButton(
              onPressed: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay(
                    hour: _untimedHour,
                    minute: _untimedMinute,
                  ),
                );
                if (picked != null) {
                  setState(() {
                    _untimedHour = picked.hour;
                    _untimedMinute = picked.minute;
                  });
                }
              },
              child: Text('$hourStr:$minStr'),
            ),
          ),

          // Timed event strategy
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Timed Events Delay'),
            subtitle: Text(
              _timedStrategy == 'next_morning'
                  ? 'Default: Next morning (same as untimed)'
                  : 'Fixed delay: $_fixedDelayMinutes min after event',
            ),
            trailing: DropdownButton<String>(
              value: _timedStrategy,
              underline: const SizedBox(),
              items: const [
                DropdownMenuItem(
                  value: 'next_morning',
                  child: Text('Next morning'),
                ),
                DropdownMenuItem(
                  value: 'fixed_delay',
                  child: Text('Fixed delay'),
                ),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _timedStrategy = val);
              },
            ),
          ),

          // Snooze duration
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Snooze Duration'),
            subtitle: Text('Postpone follow-up by $_snoozeMinutes minutes'),
            trailing: DropdownButton<int>(
              value: _snoozeMinutes,
              underline: const SizedBox(),
              items: const [
                DropdownMenuItem(value: 30, child: Text('30 min')),
                DropdownMenuItem(value: 60, child: Text('1 hour')),
                DropdownMenuItem(value: 120, child: Text('2 hours')),
                DropdownMenuItem(value: 1440, child: Text('1 day')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _snoozeMinutes = val);
              },
            ),
          ),
          const SizedBox(height: 20),

          // Save button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryNavy,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text('Save Preferences'),
            ),
          ),
        ],
      ),
    );
  }
}