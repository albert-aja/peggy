import 'package:peggy/data/models/public_holiday.dart';

/// Enum representing the nature of alignment between user payday and upcoming public holidays.
enum PaydayHolidayAlignmentType {
  /// Payday falls on Thursday/Friday right before a long weekend.
  /// Major high-spending risk as the user enters a vacation with freshly credited liquidity.
  goldenWeekend,

  /// Payday (e.g. 25th) falls on a weekend or public holiday.
  /// In Indonesian and global banking, payroll is usually credited on the preceding business day.
  earlyPaydayExpected,

  /// Holiday falls 2 to 5 days before payday ("Tanggal Tua").
  /// Liquidity is at its lowest, creating dangerous overdraft or credit card reliance.
  prePaydayCashCrunch,

  /// Major religious festival (e.g. Idul Fitri / Lebaran, Christmas) aligns with payday + THR.
  festivalBonusPlanning,

  /// Payday coincides exactly with a public holiday.
  holidayPaydayOverlap,

  /// Neutral standard timing.
  neutral,
}

/// Structured intelligence signal analyzing the interaction between Payday and Holidays.
class PaydayHolidayAlignment {
  final PaydayHolidayAlignmentType type;
  final String title;
  final String description;
  final DateTime paydayDate;
  final PublicHoliday holiday;
  final int daysDifference; // positive = holiday after payday, negative = holiday before payday
  final String riskLevel; // 'low', 'medium', 'high', 'celebration'
  final String recommendation;
  final double suggestedBuffer;

  const PaydayHolidayAlignment({
    required this.type,
    required this.title,
    required this.description,
    required this.paydayDate,
    required this.holiday,
    required this.daysDifference,
    this.riskLevel = 'medium',
    required this.recommendation,
    this.suggestedBuffer = 500000.0,
  });

  bool get isCelebratory =>
      type == PaydayHolidayAlignmentType.goldenWeekend ||
      type == PaydayHolidayAlignmentType.festivalBonusPlanning;

  bool get isCautionary =>
      type == PaydayHolidayAlignmentType.prePaydayCashCrunch;

  bool get isInformational =>
      type == PaydayHolidayAlignmentType.earlyPaydayExpected ||
      type == PaydayHolidayAlignmentType.holidayPaydayOverlap;
}

/// Advisory warning for projected spending surge ahead of public holidays or long weekends.
enum SurgeSeverity { moderate, high, extreme }

class HolidaySurgeWarning {
  final PublicHoliday holiday;
  final int daysUntilHoliday;
  final SurgeSeverity severity;
  final int projectedSurgePercentage; // e.g., 30 for +30%
  final List<String> highRiskCategories;
  final double recommendedSpendingCap;
  final double suggestedReserveBuffer;
  final String advisoryMessage;
  final int durationDays; // e.g. 3 for 3-day long weekend

  const HolidaySurgeWarning({
    required this.holiday,
    required this.daysUntilHoliday,
    required this.severity,
    required this.projectedSurgePercentage,
    required this.highRiskCategories,
    required this.recommendedSpendingCap,
    required this.suggestedReserveBuffer,
    required this.advisoryMessage,
    this.durationDays = 3,
  });

  String get severityLabel {
    switch (severity) {
      case SurgeSeverity.extreme:
        return 'Extreme Festive Surge (+$projectedSurgePercentage%)';
      case SurgeSeverity.high:
        return 'High Long-Weekend Surge (+$projectedSurgePercentage%)';
      case SurgeSeverity.moderate:
        return 'Moderate Holiday Surge (+$projectedSurgePercentage%)';
    }
  }
}

/// Comprehensive monthly aggregate of public holidays and intelligence signals.
class HolidayMonthSummary {
  final int year;
  final int month;
  final String countryCode;
  final List<PublicHoliday> holidays;
  final int totalHolidayDays;
  final int longWeekendCount;
  final List<PaydayHolidayAlignment> alignments;
  final List<HolidaySurgeWarning> surgeWarnings;

  const HolidayMonthSummary({
    required this.year,
    required this.month,
    required this.countryCode,
    required this.holidays,
    required this.totalHolidayDays,
    required this.longWeekendCount,
    this.alignments = const [],
    this.surgeWarnings = const [],
  });

  bool get hasHolidays => holidays.isNotEmpty;
  bool get hasLongWeekends => longWeekendCount > 0;
  bool get hasSurgeAlerts => surgeWarnings.isNotEmpty;
}
