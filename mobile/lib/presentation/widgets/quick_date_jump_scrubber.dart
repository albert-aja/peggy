import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/domain/services/payday_proximity_service.dart';
import 'package:peggy/presentation/widgets/payday_countdown_pill.dart';

/// Interactive Quick Date Jump Bar and Horizontal Calendar Scrubber.
///
/// Features:
/// 1. Payday Proximity Countdown Pill:
///    - Dynamic countdown badge in the scrubber header
///    - Days remaining until anticipated salary inflow
///    - Urgent cash-crunch alerts & weekend shift detection
/// 2. 1-tap quick jump buttons:
///    - "This Month" (jumps to current month & today)
///    - "Last Month" (jumps to previous month)
///    - "This Year" (jumps to start of current year)
///    - "Custom Date Picker" (triggers date picker modal for arbitrary date/year navigation)
/// 3. Horizontal timeline scrubber:
///    - Smooth scrubbing across timeline months with auto-centering
///    - Previous/Next step chevrons
///    - Active month capsule pill with "NOW" indicator for current month
class QuickDateJumpScrubber extends StatefulWidget {
  final DateTime focusedDay;
  final DateTime selectedDay;
  final ValueChanged<DateTime> onDateJump;
  final ValueChanged<DateTime>? onMonthScrub;
  final DateTime? paydayDate;
  final PaydayProximityInfo? proximityInfo;
  final double? anticipatedSalaryAmount;
  final double? safeToSpend;
  final VoidCallback? onPaydayPillTap;
  final bool showPaydayCountdownPill;
  final bool enablePaydayPulseAnimation;

  const QuickDateJumpScrubber({
    super.key,
    required this.focusedDay,
    required this.selectedDay,
    required this.onDateJump,
    this.onMonthScrub,
    this.paydayDate,
    this.proximityInfo,
    this.anticipatedSalaryAmount,
    this.safeToSpend,
    this.onPaydayPillTap,
    this.showPaydayCountdownPill = true,
    this.enablePaydayPulseAnimation = true,
  });

  @override
  State<QuickDateJumpScrubber> createState() => _QuickDateJumpScrubberState();
}

class _QuickDateJumpScrubberState extends State<QuickDateJumpScrubber> {
  late final ScrollController _scrollController;
  late final List<DateTime> _timelineMonths;
  static const double _monthItemWidth = 68.0;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _timelineMonths = _generateTimelineMonths();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToFocusedMonth(animate: false);
    });
  }

  @override
  void didUpdateWidget(covariant QuickDateJumpScrubber oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusedDay.year != widget.focusedDay.year ||
        oldWidget.focusedDay.month != widget.focusedDay.month) {
      _scrollToFocusedMonth(animate: true);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Generates 48 months from 2 years prior to 2 years ahead of current year.
  List<DateTime> _generateTimelineMonths() {
    final now = DateTime.now();
    final startYear = now.year - 2;
    final endYear = now.year + 2;

    final list = <DateTime>[];
    for (var year = startYear; year <= endYear; year++) {
      for (var month = 1; month <= 12; month++) {
        list.add(DateTime(year, month, 1));
      }
    }
    return list;
  }

  void _scrollToFocusedMonth({required bool animate}) {
    if (!_scrollController.hasClients) return;

    final index = _timelineMonths.indexWhere(
      (m) =>
          m.year == widget.focusedDay.year &&
          m.month == widget.focusedDay.month,
    );

    if (index != -1) {
      final viewportWidth = _scrollController.position.viewportDimension;
      final targetOffset =
          (index * _monthItemWidth) -
          (viewportWidth / 2) +
          (_monthItemWidth / 2);
      final clampedOffset = targetOffset.clamp(
        0.0,
        _scrollController.position.maxScrollExtent,
      );

      if (animate) {
        _scrollController.animateTo(
          clampedOffset,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOutCubic,
        );
      } else {
        _scrollController.jumpTo(clampedOffset);
      }
    }
  }

  void _stepMonth(int offset) {
    final target = DateTime(
      widget.focusedDay.year,
      widget.focusedDay.month + offset,
      1,
    );
    widget.onDateJump(target);
    widget.onMonthScrub?.call(target);
  }

  Future<void> _openCustomDatePicker(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: widget.focusedDay,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2035, 12, 31),
      helpText: 'Select Date to Jump',
      confirmText: 'Jump to Date',
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDark
                ? const ColorScheme.dark(
                    primary: AppColors.accent,
                    onPrimary: AppColors.darkBg,
                    surface: Color(0xFF1E2A2F),
                    onSurface: Colors.white,
                  )
                : const ColorScheme.light(
                    primary: AppColors.darkBg,
                    onPrimary: AppColors.white,
                    surface: Colors.white,
                    onSurface: Colors.black87,
                  ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      widget.onDateJump(picked);
      widget.onMonthScrub?.call(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final now = DateTime.now();
    final lastMonth = DateTime(now.year, now.month - 1, 1);

    final isThisMonthActive =
        widget.focusedDay.year == now.year &&
        widget.focusedDay.month == now.month;
    final isLastMonthActive =
        widget.focusedDay.year == lastMonth.year &&
        widget.focusedDay.month == lastMonth.month;
    final isThisYearStartActive =
        widget.focusedDay.year == now.year &&
        widget.focusedDay.month == 1 &&
        widget.focusedDay.day == 1;

    final computedProximity =
        widget.proximityInfo ??
        const PaydayProximityService().computeProximity(
          referenceDate: now,
          customPaydayDate: widget.paydayDate,
          safeToSpend: widget.safeToSpend,
        );

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF19252A) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.06),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Calendar Scrubber Header: Title + Payday Proximity Countdown Pill ──
          if (widget.showPaydayCountdownPill) ...[
            Padding(
              padding: const EdgeInsets.only(left: 2, right: 2, bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_month_rounded,
                        size: 13,
                        color: isDark ? Colors.white60 : Colors.black54,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'CALENDAR SCRUBBER',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: isDark ? Colors.white60 : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                  PaydayCountdownPill(
                    proximity: computedProximity,
                    enablePulseAnimation: widget.enablePaydayPulseAnimation,
                    onDateJump: (date) {
                      widget.onDateJump(date);
                      widget.onMonthScrub?.call(date);
                    },
                    onTap: widget.onPaydayPillTap,
                  ),
                ],
              ),
            ),
          ],

          // ── 1-Tap Quick Jump Buttons Row ──
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildQuickJumpButton(
                  key: const ValueKey('quick_jump_this_month'),
                  label: 'This Month',
                  icon: Icons.today_rounded,
                  isActive: isThisMonthActive,
                  onTap: () {
                    final target = DateTime(now.year, now.month, now.day);
                    widget.onDateJump(target);
                    widget.onMonthScrub?.call(target);
                  },
                  isDark: isDark,
                  primaryColor: theme.primaryColor,
                ),
                const SizedBox(width: 6),
                _buildQuickJumpButton(
                  key: const ValueKey('quick_jump_last_month'),
                  label: 'Last Month',
                  icon: Icons.history_rounded,
                  isActive: isLastMonthActive,
                  onTap: () {
                    final target = DateTime(now.year, now.month - 1, 1);
                    widget.onDateJump(target);
                    widget.onMonthScrub?.call(target);
                  },
                  isDark: isDark,
                  primaryColor: theme.primaryColor,
                ),
                const SizedBox(width: 6),
                _buildQuickJumpButton(
                  key: const ValueKey('quick_jump_this_year'),
                  label: 'This Year',
                  icon: Icons.calendar_today_outlined,
                  isActive: isThisYearStartActive,
                  onTap: () {
                    final target = DateTime(now.year, 1, 1);
                    widget.onDateJump(target);
                    widget.onMonthScrub?.call(target);
                  },
                  isDark: isDark,
                  primaryColor: theme.primaryColor,
                ),
                const SizedBox(width: 6),
                _buildQuickJumpButton(
                  key: const ValueKey('quick_jump_custom_picker'),
                  label: 'Custom Date Picker',
                  icon: Icons.edit_calendar_rounded,
                  isActive: false,
                  onTap: () => _openCustomDatePicker(context),
                  isDark: isDark,
                  primaryColor: theme.primaryColor,
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // ── Horizontal Calendar Scrubber Strip ──
          Container(
            height: 56,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF131D21) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : Colors.black.withValues(alpha: 0.05),
              ),
            ),
            child: Row(
              children: [
                // Step Back Chevron
                IconButton(
                  key: const ValueKey('calendar_scrubber_prev'),
                  icon: const Icon(Icons.chevron_left_rounded, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  tooltip: 'Previous Month',
                  color: isDark ? Colors.grey.shade400 : Colors.grey.shade700,
                  onPressed: () => _stepMonth(-1),
                ),

                // Scrubber Timeline List
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    scrollDirection: Axis.horizontal,
                    itemCount: _timelineMonths.length,
                    itemBuilder: (context, index) {
                      final monthDate = _timelineMonths[index];
                      final isSelectedMonth =
                          monthDate.year == widget.focusedDay.year &&
                          monthDate.month == widget.focusedDay.month;
                      final isCurrentMonth =
                          monthDate.year == now.year &&
                          monthDate.month == now.month;

                      return _buildScrubberItem(
                        key: ValueKey(
                          'scrubber_month_${monthDate.year}_${monthDate.month}',
                        ),
                        date: monthDate,
                        isSelected: isSelectedMonth,
                        isNow: isCurrentMonth,
                        isDark: isDark,
                        primaryColor: theme.primaryColor,
                        onTap: () {
                          final target = DateTime(
                            monthDate.year,
                            monthDate.month,
                            1,
                          );
                          widget.onDateJump(target);
                          widget.onMonthScrub?.call(target);
                        },
                      );
                    },
                  ),
                ),

                // Step Forward Chevron
                IconButton(
                  key: const ValueKey('calendar_scrubber_next'),
                  icon: const Icon(Icons.chevron_right_rounded, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  tooltip: 'Next Month',
                  color: isDark ? Colors.grey.shade400 : Colors.grey.shade700,
                  onPressed: () => _stepMonth(1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickJumpButton({
    required Key key,
    required String label,
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
    required bool isDark,
    required Color primaryColor,
  }) {
    final activeBg = isDark ? AppColors.accent : AppColors.darkBg;
    final activeFg = isDark ? AppColors.darkBg : Colors.white;

    final inactiveBg = isDark ? const Color(0xFF223138) : Colors.white;
    final inactiveFg = isDark ? Colors.grey.shade300 : Colors.grey.shade800;

    return InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Semantics(
        button: true,
        label: label,
        selected: isActive,
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isActive ? activeBg : inactiveBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isActive
                      ? activeBg
                      : (isDark
                            ? Colors.white.withValues(alpha: 0.1)
                            : Colors.black.withValues(alpha: 0.08)),
                ),
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: activeBg.withValues(alpha: 0.3),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 13, color: isActive ? activeFg : inactiveFg),
                  const SizedBox(width: 5),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isActive ? FontWeight.bold : FontWeight.w600,
                      color: isActive ? activeFg : inactiveFg,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScrubberItem({
    required Key key,
    required DateTime date,
    required bool isSelected,
    required bool isNow,
    required bool isDark,
    required Color primaryColor,
    required VoidCallback onTap,
  }) {
    final monthName = DateFormat('MMM').format(date);
    final yearSuffix = '\'${date.year.toString().substring(2)}';

    final activeBg = isDark ? AppColors.accent : AppColors.darkBg;
    final activeFg = isDark ? AppColors.darkBg : Colors.white;

    return Center(
      child: InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Semantics(
          button: true,
          selected: isSelected,
          label: DateFormat('MMMM yyyy').format(date),
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: _monthItemWidth - 8,
                constraints: const BoxConstraints(minHeight: 48),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(vertical: 3),
                decoration: BoxDecoration(
                  color: isSelected ? activeBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected
                        ? activeBg
                        : (isNow
                              ? (isDark ? AppColors.accent : AppColors.darkBg)
                              : Colors.transparent),
                    width: isNow && !isSelected ? 1.2 : 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          monthName,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isSelected || isNow
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: isSelected
                                ? activeFg
                                : (isDark ? Colors.white70 : Colors.black87),
                          ),
                        ),
                        if (isNow && !isSelected) ...[
                          const SizedBox(width: 2),
                          Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.accent
                                  : AppColors.darkBg,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      yearSuffix,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w500,
                        color: isSelected
                            ? activeFg.withValues(alpha: 0.8)
                            : (isDark
                                  ? Colors.grey.shade400
                                  : Colors.grey.shade600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
