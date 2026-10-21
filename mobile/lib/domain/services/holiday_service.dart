import 'package:dio/dio.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/datasources/local/indonesian_holidays_fallback.dart';
import 'package:peggy/data/datasources/local/local_holiday_repository.dart';
import 'package:peggy/data/models/holiday_intelligence_models.dart';
import 'package:peggy/data/models/public_holiday.dart';

/// Primary domain service orchestrating Holiday & Calendar Intelligence.
///
/// Features:
/// 1. Nager.Date API integration (v3) with resilient offline caching.
/// 2. Indonesian Tanggal Merah & Cuti Bersama recognition.
/// 3. Long-weekend clustering and visual tagging.
/// 4. Payday + Holiday alignment diagnostics (Golden Weekend, Early Payday, Cash Crunch).
/// 5. Pre-holiday budget surge warnings with Safe-to-Spend liquidity buffer recommendations.
class HolidayService {
  static const String _kCountryCodePrefKey = 'peggy_holiday_country_code';
  static const String _kNagerApiBaseUrl = 'https://date.nager.at/api/v3/PublicHolidays';

  final Dio _dio;
  final LocalHolidayRepository _repository;

  // In-memory cache by "countryCode_year"
  final Map<String, List<PublicHoliday>> _memoryCache = {};

  HolidayService({
    Dio? dio,
    LocalHolidayRepository? repository,
  })  : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 6),
                receiveTimeout: const Duration(seconds: 6),
                headers: {'Accept': 'application/json'},
              ),
            ),
        _repository = repository ?? LocalHolidayRepository();

  // ─────────────────────────────────────────────────────────────────────────
  // Country code preferences
  // ─────────────────────────────────────────────────────────────────────────

  Future<String> getSelectedCountryCode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_kCountryCodePrefKey) ?? 'ID';
    } catch (_) {
      return 'ID';
    }
  }

  Future<void> setSelectedCountryCode(String countryCode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kCountryCodePrefKey, countryCode.toUpperCase());
      _memoryCache.clear();
    } catch (_) {}
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Core Holiday Fetching & Caching
  // ─────────────────────────────────────────────────────────────────────────

  /// Retrieves public holidays for a given year and country code.
  /// Seamlessly cascades: Memory -> Remote API -> SQLite Cache -> Embedded Fallback.
  Future<List<PublicHoliday>> getHolidaysForYear(
    int year, {
    String? countryCode,
    bool forceRefresh = false,
  }) async {
    final country = (countryCode ?? await getSelectedCountryCode()).toUpperCase();
    final cacheKey = '${country}_$year';

    if (!forceRefresh && _memoryCache.containsKey(cacheKey)) {
      return _memoryCache[cacheKey]!;
    }

    // Check local database first if not forcing a refresh
    if (!forceRefresh) {
      final cached = await _repository.getHolidays(country, year);
      if (cached.isNotEmpty) {
        _memoryCache[cacheKey] = cached;
        return cached;
      }
    }

    // Try fetching from Nager.Date API
    try {
      final url = '$_kNagerApiBaseUrl/$year/$country';
      final response = await _dio.get<List<dynamic>>(url);

      if (response.statusCode == 200 && response.data != null) {
        final List<PublicHoliday> apiHolidays = response.data!
            .map((item) =>
                PublicHoliday.fromJson(item as Map<String, dynamic>))
            .toList();

        // For Indonesia, merge with any national Cuti Bersama from our curated dataset
        List<PublicHoliday> consolidated = apiHolidays;
        if (country == 'ID') {
          consolidated = _mergeWithIndonesianCutiBersama(year, apiHolidays);
        }

        consolidated.sort((a, b) => a.date.compareTo(b.date));

        // Persist to SQLite
        await _repository.saveHolidays(consolidated);
        _memoryCache[cacheKey] = consolidated;
        return consolidated;
      }
    } catch (_) {
      // Remote fetch failed (offline, timeout, or invalid country code)
    }

    // Check local database on fallback
    final dbFallback = await _repository.getHolidays(country, year);
    if (dbFallback.isNotEmpty) {
      _memoryCache[cacheKey] = dbFallback;
      return dbFallback;
    }

    // If Indonesia and DB is empty, use the embedded fallback catalog and seed database
    if (country == 'ID') {
      final embedded = IndonesianHolidaysFallback.getHolidaysForYear(year);
      await _repository.saveHolidays(embedded);
      _memoryCache[cacheKey] = embedded;
      return embedded;
    }

    return [];
  }

  /// Merges remote Nager API results with official Indonesian Cuti Bersama.
  List<PublicHoliday> _mergeWithIndonesianCutiBersama(
    int year,
    List<PublicHoliday> apiHolidays,
  ) {
    final fallbackList = IndonesianHolidaysFallback.getHolidaysForYear(year);
    final existingDates = apiHolidays.map((h) => h.date).toSet();

    final List<PublicHoliday> merged = List.from(apiHolidays);
    for (final fb in fallbackList) {
      if (!existingDates.contains(fb.date)) {
        merged.add(fb);
      }
    }
    return merged;
  }

  /// Retrieves holidays for a specific month.
  Future<List<PublicHoliday>> getHolidaysForMonth(
    int year,
    int month, {
    String? countryCode,
  }) async {
    final yearHolidays =
        await getHolidaysForYear(year, countryCode: countryCode);
    final monthStr = month.toString().padLeft(2, '0');
    final prefix = '$year-$monthStr-';

    return yearHolidays.where((h) => h.date.startsWith(prefix)).toList();
  }

  /// Returns true if the date is a registered public holiday.
  Future<bool> isHoliday(DateTime date, {String? countryCode}) async {
    final holidays =
        await getHolidaysForYear(date.year, countryCode: countryCode);
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    return holidays.any((h) => h.date == dateStr);
  }

  /// Returns the holiday record for a specific date if one exists.
  Future<PublicHoliday?> getHolidayForDate(
    DateTime date, {
    String? countryCode,
  }) async {
    final holidays =
        await getHolidaysForYear(date.year, countryCode: countryCode);
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    try {
      return holidays.firstWhere((h) => h.date == dateStr);
    } catch (_) {
      return null;
    }
  }

  /// In Indonesian tradition, Sundays and official national holidays are "Tanggal Merah".
  Future<bool> isTanggalMerah(DateTime date, {String? countryCode}) async {
    if (date.weekday == DateTime.sunday) return true;
    return await isHoliday(date, countryCode: countryCode);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Long Weekend Detection
  // ─────────────────────────────────────────────────────────────────────────

  /// Identifies long weekends (3-day or 4-day clusters involving public holidays).
  List<PublicHoliday> detectLongWeekends(List<PublicHoliday> holidays) {
    return holidays.where((h) => h.isLongWeekend).toList();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Payday + Holiday Alignment Intelligence
  // ─────────────────────────────────────────────────────────────────────────

  /// Analyzes how the user's scheduled payday interacts with public holidays.
  /// Identifies Golden Weekends, Early Paydays, and Cash Crunch risks.
  List<PaydayHolidayAlignment> computePaydayAlignment({
    required DateTime paydayDate,
    required List<PublicHoliday> monthHolidays,
  }) {
    final alignments = <PaydayHolidayAlignment>[];
    final paydayWeekday = paydayDate.weekday;

    // 1. Check if Payday itself falls on a Weekend or Public Holiday -> Early Payday Expected
    final isPaydayWeekend =
        paydayWeekday == DateTime.saturday || paydayWeekday == DateTime.sunday;
    final overlapHoliday = monthHolidays
        .where((h) => h.date == DateFormat('yyyy-MM-dd').format(paydayDate))
        .firstOrNull;

    if (overlapHoliday != null || isPaydayWeekend) {
      final precedingFriday = _findPrecedingBusinessDay(paydayDate);
      final earlyDays = paydayDate.difference(precedingFriday).inDays;

      alignments.add(
        PaydayHolidayAlignment(
          type: PaydayHolidayAlignmentType.earlyPaydayExpected,
          title: 'Early Payday Anticipated',
          description: overlapHoliday != null
              ? 'Your payday (${DateFormat('MMM d').format(paydayDate)}) coincides with ${overlapHoliday.localName}. Indonesian banking payroll typically deposits salary on the preceding business day (${DateFormat('EEEE, MMM d').format(precedingFriday)}).'
              : 'Your payday falls on a weekend (${DateFormat('EEEE').format(paydayDate)}). Your employer is expected to process payroll earlier on ${DateFormat('EEEE, MMM d').format(precedingFriday)}.',
          paydayDate: paydayDate,
          holiday: overlapHoliday ??
              PublicHoliday(
                date: DateFormat('yyyy-MM-dd').format(paydayDate),
                localName: 'Weekend Payday',
                name: 'Weekend Payday',
              ),
          daysDifference: -earlyDays,
          riskLevel: 'celebration',
          recommendation:
              'Adjust scheduled bills and automatic pocket allocations to align with early fund arrival.',
          suggestedBuffer: 0,
        ),
      );
    }

    // 2. Scan holidays in proximity to payday (within -6 to +6 days)
    for (final holiday in monthHolidays) {
      final diff = holiday.dateTime.difference(paydayDate).inDays;

      // ── Scenario A: Golden Weekend (Payday right before a 3-day or 4-day weekend)
      if (diff >= 0 && diff <= 3 && holiday.isLongWeekend) {
        alignments.add(
          PaydayHolidayAlignment(
            type: PaydayHolidayAlignmentType.goldenWeekend,
            title: '🌴 Golden Long Weekend Ahead',
            description:
                'Payday on ${DateFormat('MMM d').format(paydayDate)} connects directly with a long weekend for ${holiday.localName}. You have fresh liquidity entering the holiday.',
            paydayDate: paydayDate,
            holiday: holiday,
            daysDifference: diff,
            riskLevel: 'celebration',
            recommendation:
                'Set a strict discretionary entertainment cap to prevent burning a large portion of your salary in the first 72 hours.',
            suggestedBuffer: 1000000.0,
          ),
        );
      }

      // ── Scenario B: Pre-Payday Cash Crunch (Holiday 2 to 5 days before Payday)
      else if (diff >= -5 && diff <= -1) {
        final absDiff = diff.abs();
        alignments.add(
          PaydayHolidayAlignment(
            type: PaydayHolidayAlignmentType.prePaydayCashCrunch,
            title: '⚠️ Pre-Payday Holiday Cash Crunch ("Tanggal Tua")',
            description:
                '${holiday.localName} falls $absDiff day(s) before your next salary arrives. Cash availability is typically at its monthly lowest right before payday.',
            paydayDate: paydayDate,
            holiday: holiday,
            daysDifference: diff,
            riskLevel: 'high',
            recommendation:
                'Avoid impulse leisure spending and rely on your Safe-to-Spend buffer. Postpone major non-essential expenses until payday.',
            suggestedBuffer: 600000.0,
          ),
        );
      }

      // ── Scenario C: Religious Festival & Bonus Alignment (Lebaran / Christmas)
      else if (_isMajorReligiousFestival(holiday) && diff.abs() <= 10) {
        alignments.add(
          PaydayHolidayAlignment(
            type: PaydayHolidayAlignmentType.festivalBonusPlanning,
            title: '🎉 Festival & THR Allocation Timing',
            description:
                '${holiday.localName} aligns closely with this payroll cycle. Festive spending (THR, hampers, family gifts) spikes significantly.',
            paydayDate: paydayDate,
            holiday: holiday,
            daysDifference: diff,
            riskLevel: 'medium',
            recommendation:
                'Segregate holiday gift funds into a separate Goal Pocket envelope immediately upon receiving your salary or THR bonus.',
            suggestedBuffer: 2500000.0,
          ),
        );
      }
    }

    return alignments;
  }

  DateTime _findPrecedingBusinessDay(DateTime date) {
    var check = date.subtract(const Duration(days: 1));
    while (check.weekday == DateTime.saturday || check.weekday == DateTime.sunday) {
      check = check.subtract(const Duration(days: 1));
    }
    return check;
  }

  bool _isMajorReligiousFestival(PublicHoliday holiday) {
    final lower = holiday.localName.toLowerCase();
    return lower.contains('fitri') ||
        lower.contains('natal') ||
        lower.contains('adha') ||
        lower.contains('imlek') ||
        lower.contains('nyepi') ||
        lower.contains('waisak');
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Pre-Holiday Budget Surge Warning Engine
  // ─────────────────────────────────────────────────────────────────────────

  /// Evaluates upcoming holidays within the next 14 days and warns of projected spending surges.
  List<HolidaySurgeWarning> computeSurgeWarnings({
    required DateTime referenceDate,
    required List<PublicHoliday> holidays,
    double currentSafeToSpend = 3000000.0,
  }) {
    final warnings = <HolidaySurgeWarning>[];
    final refDay = DateTime(referenceDate.year, referenceDate.month, referenceDate.day);

    for (final holiday in holidays) {
      final hDay = DateTime(holiday.dateTime.year, holiday.dateTime.month, holiday.dateTime.day);
      final daysUntil = hDay.difference(refDay).inDays;

      // Only evaluate upcoming holidays within a 14-day lookahead window
      if (daysUntil < 0 || daysUntil > 14) continue;

      final isMajor = _isMajorReligiousFestival(holiday);
      final isLong = holiday.isLongWeekend;

      SurgeSeverity severity;
      int surgePct;
      List<String> categories;
      double recommendedCap;
      double recommendedBuffer;
      String message;

      if (isMajor) {
        severity = SurgeSeverity.extreme;
        surgePct = 65;
        categories = ['Gifts & Family', 'Food & Dining', 'Travel & Mudik', 'Shopping'];
        recommendedBuffer = 1500000.0;
        recommendedCap = currentSafeToSpend * 0.45;
        message =
            '${holiday.localName} is in $daysUntil day(s). Festive seasons historically surge discretionary spending by +$surgePct%. Maintain a safe liquidity buffer.';
      } else if (isLong) {
        severity = SurgeSeverity.high;
        surgePct = 40;
        categories = ['Dining Out', 'Leisure & Entertainment', 'Fuel & Transport'];
        recommendedBuffer = 750000.0;
        recommendedCap = currentSafeToSpend * 0.30;
        message =
            'Long weekend for ${holiday.localName} starts in $daysUntil day(s). Leisure and dining spending typically surges by +$surgePct%.';
      } else {
        severity = SurgeSeverity.moderate;
        surgePct = 25;
        categories = ['Cafes & Dining', 'Entertainment'];
        recommendedBuffer = 400000.0;
        recommendedCap = currentSafeToSpend * 0.20;
        message =
            'Mid-week public holiday (${holiday.localName}) in $daysUntil day(s). Anticipate moderate dining and leisure spending.';
      }

      warnings.add(
        HolidaySurgeWarning(
          holiday: holiday,
          daysUntilHoliday: daysUntil,
          severity: severity,
          projectedSurgePercentage: surgePct,
          highRiskCategories: categories,
          recommendedSpendingCap: recommendedCap,
          suggestedReserveBuffer: recommendedBuffer,
          advisoryMessage: message,
          durationDays: isLong ? 3 : 1,
        ),
      );
    }

    warnings.sort((a, b) => a.daysUntilHoliday.compareTo(b.daysUntilHoliday));
    return warnings;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Comprehensive Monthly Summary
  // ─────────────────────────────────────────────────────────────────────────

  /// Assembles a complete monthly holiday intelligence summary.
  Future<HolidayMonthSummary> generateMonthSummary({
    required int year,
    required int month,
    String? countryCode,
    DateTime? paydayDate,
    double currentSafeToSpend = 3000000.0,
  }) async {
    final country = (countryCode ?? await getSelectedCountryCode()).toUpperCase();
    final monthHolidays =
        await getHolidaysForMonth(year, month, countryCode: country);

    final longWeekends = detectLongWeekends(monthHolidays);

    // Default to the 25th of the current month if not explicitly specified
    final effectivePayday = paydayDate ?? DateTime(year, month, 25);

    final alignments = computePaydayAlignment(
      paydayDate: effectivePayday,
      monthHolidays: monthHolidays,
    );

    final now = DateTime.now();
    final surgeWarnings = computeSurgeWarnings(
      referenceDate: now,
      holidays: monthHolidays,
      currentSafeToSpend: currentSafeToSpend,
    );

    return HolidayMonthSummary(
      year: year,
      month: month,
      countryCode: country,
      holidays: monthHolidays,
      totalHolidayDays: monthHolidays.length,
      longWeekendCount: longWeekends.length,
      alignments: alignments,
      surgeWarnings: surgeWarnings,
    );
  }
}
