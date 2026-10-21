import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/holiday_intelligence_models.dart';
import 'package:peggy/data/models/public_holiday.dart';
import 'package:peggy/presentation/providers/holiday_provider.dart';
import 'package:peggy/presentation/screens/activity_form_screen.dart';
import 'package:peggy/presentation/widgets/holiday_surge_warning_card.dart';
import 'package:peggy/presentation/widgets/payday_alignment_card.dart';

/// Modal bottom sheet displaying comprehensive Holiday & Calendar Intelligence.
/// Allows users to view holiday details, Tanggal Merah breakdowns, long weekends,
/// payday alignment diagnostics, and pre-holiday budget surge warnings.
class HolidayIntelligenceSheet extends StatefulWidget {
  final PublicHoliday? initialHoliday;

  const HolidayIntelligenceSheet({
    super.key,
    this.initialHoliday,
  });

  static Future<void> show(
    BuildContext context, {
    PublicHoliday? initialHoliday,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => HolidayIntelligenceSheet(initialHoliday: initialHoliday),
    );
  }

  @override
  State<HolidayIntelligenceSheet> createState() =>
      _HolidayIntelligenceSheetState();
}

class _HolidayIntelligenceSheetState extends State<HolidayIntelligenceSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  PublicHoliday? _selectedHoliday;

  // Supported country codes for the switcher
  final List<Map<String, String>> _countries = const [
    {'code': 'ID', 'name': 'Indonesia', 'flag': '🇮🇩'},
    {'code': 'US', 'name': 'United States', 'flag': '🇺🇸'},
    {'code': 'SG', 'name': 'Singapore', 'flag': '🇸🇬'},
    {'code': 'MY', 'name': 'Malaysia', 'flag': '🇲🇾'},
    {'code': 'GB', 'name': 'United Kingdom', 'flag': '🇬🇧'},
    {'code': 'JP', 'name': 'Japan', 'flag': '🇯🇵'},
  ];

  @override
  void initState() {
    super.initState();
    _selectedHoliday = widget.initialHoliday;
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final holidayProv = context.watch<HolidayProvider>();

    final monthHolidays = holidayProv.monthHolidays;
    final alignments = holidayProv.monthAlignments;
    final surgeWarnings = holidayProv.monthSurgeWarnings;

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF141E22) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.2),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 8),
              width: 44,
              height: 4.5,
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[700] : Colors.grey[300],
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 16, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.celebration_rounded,
                          color: Color(0xFFDC2626),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Holiday & Calendar Intelligence',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${DateFormat('MMMM yyyy').format(holidayProv.focusedMonth)} • ${holidayProv.selectedCountryCode}',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          // Country Selector Chips Strip
          SizedBox(
            height: 38,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              scrollDirection: Axis.horizontal,
              itemCount: _countries.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final country = _countries[index];
                final isSelected =
                    country['code'] == holidayProv.selectedCountryCode;
                return ChoiceChip(
                  label: Text('${country['flag']} ${country['code']}'),
                  selected: isSelected,
                  selectedColor: const Color(0xFFDC2626),
                  labelStyle: TextStyle(
                    color: isSelected
                        ? Colors.white
                        : (isDark ? Colors.grey[300] : Colors.grey[700]),
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  ),
                  onSelected: (selected) {
                    if (selected) {
                      holidayProv.changeCountry(country['code']!);
                    }
                  },
                );
              },
            ),
          ),

          // Specific Holiday Hero Card (if opened on a holiday or tapped)
          if (_selectedHoliday != null)
            _buildFocusedHolidayHero(context, _selectedHoliday!, isDark),

          // Navigation Tabs
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E2A2F) : Colors.grey[100],
              borderRadius: BorderRadius.circular(12),
            ),
            child: TabBar(
              controller: _tabController,
              labelColor: isDark ? Colors.white : AppColors.darkBg,
              unselectedLabelColor:
                  isDark ? Colors.grey[400] : Colors.grey[600],
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                color: isDark
                    ? const Color(0xFF2D3C42)
                    : Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 4,
                  ),
                ],
              ),
              tabs: [
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.calendar_today_rounded, size: 14),
                      const SizedBox(width: 4),
                      Text('Holidays (${monthHolidays.length})',
                          style: const TextStyle(fontSize: 11.5)),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.handshake_outlined, size: 14),
                      const SizedBox(width: 4),
                      Text('Payday (${alignments.length})',
                          style: const TextStyle(fontSize: 11.5)),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.bolt_rounded, size: 14),
                      const SizedBox(width: 4),
                      Text('Surges (${surgeWarnings.length})',
                          style: const TextStyle(fontSize: 11.5)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Tab Bar Views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // Tab 1: Holidays List & Tanggal Merah
                _buildHolidaysListTab(context, monthHolidays, isDark),

                // Tab 2: Payday Alignment Insights
                _buildPaydayAlignmentTab(context, alignments, isDark),

                // Tab 3: Pre-Holiday Budget Surge Warnings
                _buildSurgeWarningsTab(context, surgeWarnings, isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Hero card displaying full detail for the selected holiday.
  Widget _buildFocusedHolidayHero(
    BuildContext context,
    PublicHoliday holiday,
    bool isDark,
  ) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF3B1515), const Color(0xFF1E2A2F)]
              : [const Color(0xFFFEF2F2), const Color(0xFFFFF7ED)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFDC2626).withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDC2626),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Tanggal Merah',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (holiday.isCutiBersama) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD97706),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'Cuti Bersama',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                  if (holiday.isLongWeekend) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0D9488),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        '🌴 3-Day Weekend',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              InkWell(
                onTap: () => setState(() => _selectedHoliday = null),
                child: const Icon(Icons.close, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            holiday.localName,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF991B1B),
            ),
          ),
          if (holiday.name.isNotEmpty &&
              holiday.name.toLowerCase() != holiday.localName.toLowerCase()) ...[
            const SizedBox(height: 2),
            Text(
              holiday.name,
              style: TextStyle(
                fontSize: 12.5,
                fontStyle: FontStyle.italic,
                color: isDark ? Colors.grey[400] : Colors.grey[700],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.event, size: 14, color: Color(0xFFDC2626)),
              const SizedBox(width: 4),
              Text(
                holiday.formattedDate(),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ActivityFormScreen(
                        initialDate: holiday.dateTime,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.add, size: 14),
                label: const Text('Plan Spending', style: TextStyle(fontSize: 11)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.darkBg,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Tab 1: List of holidays in the month.
  Widget _buildHolidaysListTab(
    BuildContext context,
    List<PublicHoliday> holidays,
    bool isDark,
  ) {
    if (holidays.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.event_busy_rounded,
                size: 40,
                color: isDark ? Colors.grey[600] : Colors.grey[400],
              ),
              const SizedBox(height: 12),
              Text(
                'No public holidays this month',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Regular working schedule applies throughout the month.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: holidays.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final holiday = holidays[index];
        final isSelected = _selectedHoliday?.date == holiday.date;

        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            setState(() => _selectedHoliday = holiday);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected
                  ? const Color(0xFFEF4444).withValues(alpha: 0.15)
                  : (isDark ? const Color(0xFF1E2A2F) : Colors.white),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? const Color(0xFFDC2626)
                    : (isDark ? Colors.grey[800]! : Colors.grey[200]!),
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                // Date pill
                Container(
                  width: 52,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDC2626).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(0xFFDC2626).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        DateFormat('d').format(holiday.dateTime),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                      Text(
                        DateFormat('MMM').format(holiday.dateTime),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // Name & details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              holiday.localName,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (holiday.isLongWeekend)
                            Container(
                              margin: const EdgeInsets.only(left: 6),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0D9488),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                '🌴 Long Weekend',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        DateFormat('EEEE').format(holiday.dateTime),
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Tab 2: Payday alignment insights.
  Widget _buildPaydayAlignmentTab(
    BuildContext context,
    List<PaydayHolidayAlignment> alignments,
    bool isDark,
  ) {
    if (alignments.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                size: 40,
                color: isDark ? Colors.grey[600] : Colors.grey[400],
              ),
              const SizedBox(height: 12),
              Text(
                'No payday conflict detected',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Payday is comfortably separated from public holidays this month.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: alignments.length,
      itemBuilder: (context, index) {
        return PaydayAlignmentCard(alignment: alignments[index]);
      },
    );
  }

  /// Tab 3: Pre-holiday budget surge warnings.
  Widget _buildSurgeWarningsTab(
    BuildContext context,
    List<HolidaySurgeWarning> warnings,
    bool isDark,
  ) {
    if (warnings.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.shield_outlined,
                size: 40,
                color: isDark ? Colors.grey[600] : Colors.grey[400],
              ),
              const SizedBox(height: 12),
              Text(
                'No immediate spending surge alerts',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'No major holidays or long weekends in the next 14-day window.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: warnings.length,
      itemBuilder: (context, index) {
        return HolidaySurgeWarningCard(warning: warnings[index]);
      },
    );
  }
}
