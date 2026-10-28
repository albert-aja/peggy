import 'package:peggy/domain/services/peep_shield_service.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/financial_obligation.dart';

/// Pre-payday budget urgency level for visual alerting.
enum PaydayUrgencyLevel {
  celebration, // Today is payday!
  cashCrunch, // 1 - 3 days before payday; cash is tightest
  normal, // > 3 days away
  passed, // Payday has already passed for this reference
}

/// Immutable data capsule holding payday proximity countdown intelligence.
class PaydayProximityInfo {
  final DateTime paydayDate;
  final DateTime originalScheduledDate;
  final int daysRemaining;
  final bool isEarlyPayday;
  final double? anticipatedSalaryAmount;
  final double? safeToSpendBuffer;
  final double? dailySafeRunRate;
  final String? obligationTitle;

  const PaydayProximityInfo({
    required this.paydayDate,
    required this.originalScheduledDate,
    required this.daysRemaining,
    this.isEarlyPayday = false,
    this.anticipatedSalaryAmount,
    this.safeToSpendBuffer,
    this.dailySafeRunRate,
    this.obligationTitle,
  });

  bool get isToday => daysRemaining == 0;
  bool get isTomorrow => daysRemaining == 1;
  bool get isPassed => daysRemaining < 0;
  bool get isCashCrunchWindow => daysRemaining >= 1 && daysRemaining <= 3;

  PaydayUrgencyLevel get urgencyLevel {
    if (isToday) return PaydayUrgencyLevel.celebration;
    if (isCashCrunchWindow) return PaydayUrgencyLevel.cashCrunch;
    if (isPassed) return PaydayUrgencyLevel.passed;
    return PaydayUrgencyLevel.normal;
  }

  /// Compact pill label formatted for horizontal scrubber headers.
  String get pillLabel {
    if (isToday) {
      return '🎉 Payday Today!';
    } else if (isTomorrow) {
      return isEarlyPayday ? '⚡ Early Payday: Tomorrow' : '💰 Payday: Tomorrow';
    } else if (daysRemaining > 1) {
      final prefix = isEarlyPayday ? '⚡ Early Payday' : '💰 Payday';
      return '$prefix in $daysRemaining days';
    } else {
      return 'Payday passed';
    }
  }

  /// Ultra-compact label when screen width is constrained.
  String get shortPillLabel {
    if (isToday) {
      return '🎉 Today';
    } else if (isTomorrow) {
      return isEarlyPayday ? '⚡ 1d left' : '💰 1d left';
    } else if (daysRemaining > 1) {
      final prefix = isEarlyPayday ? '⚡' : '💰';
      return '$prefix ${daysRemaining}d left';
    } else {
      return 'Passed';
    }
  }

  /// Visual theme colors corresponding to urgency and celebration.
  Color getUrgencyColor(bool isDark) {
    switch (urgencyLevel) {
      case PaydayUrgencyLevel.celebration:
        return const Color(0xFF10B981); // Emerald celebration green
      case PaydayUrgencyLevel.cashCrunch:
        return const Color(0xFFF59E0B); // Amber warning glow
      case PaydayUrgencyLevel.normal:
        return isDark ? AppColors.accent : const Color(0xFF0F766E);
      case PaydayUrgencyLevel.passed:
        return isDark ? Colors.grey.shade600 : Colors.grey.shade500;
    }
  }

  /// Detailed human-readable subtitle for pre-payday cash budgeting modal.
  String get formattedPaydayDate {
    return DateFormat('EEEE, MMM d, yyyy').format(paydayDate);
  }

  /// Formatted anticipated salary nominal.
  String get formattedSalaryNominal {
    final amount = anticipatedSalaryAmount ?? 10000000.0;
    return 'Rp ${PeepMask.fmt(NumberFormat('#,##0', 'id_ID'), amount.round())}';
  }

  /// Formatted safe daily spend run rate until salary deposit.
  String get formattedDailyRunRate {
    if (dailySafeRunRate == null || dailySafeRunRate! <= 0) {
      return 'Rp 0 / day';
    }
    return 'Rp ${PeepMask.fmt(NumberFormat('#,##0', 'id_ID'), dailySafeRunRate!.round())} / day';
  }
}

/// Engine computing proximity, holiday/weekend shifts, and safe daily runways.
class PaydayProximityService {
  const PaydayProximityService();

  /// Calculates payday countdown and cash budgeting metadata.
  ///
  /// - [referenceDate]: Date to count down from (defaults to today midnight).
  /// - [customPaydayDate]: Optional explicit target payday override.
  /// - [obligations]: Active obligations to scan for scheduled salary inflows.
  /// - [safeToSpend]: Current safe-to-spend envelope buffer.
  /// - [defaultPaydayDay]: Standard monthly payroll date (Indonesian default = 25th).
  /// - [autoShiftWeekend]: Adjusts weekend paydays (Saturday/Sunday) to preceding Friday.
  PaydayProximityInfo computeProximity({
    DateTime? referenceDate,
    DateTime? customPaydayDate,
    List<FinancialObligation>? obligations,
    double? safeToSpend,
    int defaultPaydayDay = 25,
    bool autoShiftWeekend = true,
  }) {
    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    DateTime targetDate;
    DateTime originalDate;
    bool isEarlyPayday = false;
    double? salaryAmount;
    String? title;

    if (customPaydayDate != null) {
      originalDate = DateTime(
        customPaydayDate.year,
        customPaydayDate.month,
        customPaydayDate.day,
      );
      targetDate = originalDate;
    } else {
      // 1. Try finding scheduled salary obligation
      FinancialObligation? scheduledSalary;
      if (obligations != null && obligations.isNotEmpty) {
        final salaryCandidates = obligations.where((ob) {
          if (ob.isCancelled || ob.isSkipped) return false;
          final isSalaryType = ob.type == ObligationType.salary;
          final isSalaryCategory =
              ob.category.toLowerCase().contains('salary') ||
              ob.title.toLowerCase().contains('salary') ||
              ob.title.toLowerCase().contains('gaji') ||
              ob.title.toLowerCase().contains('payroll');
          return isSalaryType || (ob.isInflow && isSalaryCategory);
        }).toList()
          ..sort((a, b) => a.date.compareTo(b.date));

        for (final cand in salaryCandidates) {
          final candDate =
              DateTime(cand.date.year, cand.date.month, cand.date.day);
          if (!candDate.isBefore(today)) {
            scheduledSalary = cand;
            break;
          }
        }
      }

      if (scheduledSalary != null) {
        originalDate = DateTime(
          scheduledSalary.date.year,
          scheduledSalary.date.month,
          scheduledSalary.date.day,
        );
        targetDate = originalDate;
        salaryAmount = scheduledSalary.amount;
        title = scheduledSalary.title;
      } else {
        // 2. Fallback to standard payroll day (e.g., 25th)
        int targetYear = today.year;
        int targetMonth = today.month;

        // If today is strictly past the default payday in current month, project next month
        final currentMonthPayday = _computeTargetDateWithShift(
          targetYear,
          targetMonth,
          defaultPaydayDay,
          autoShiftWeekend,
        );

        if (today.isAfter(currentMonthPayday.shiftedDate)) {
          targetMonth += 1;
          if (targetMonth > 12) {
            targetMonth = 1;
            targetYear += 1;
          }
        }

        final targetWithShift = _computeTargetDateWithShift(
          targetYear,
          targetMonth,
          defaultPaydayDay,
          autoShiftWeekend,
        );

        originalDate = targetWithShift.originalDate;
        targetDate = targetWithShift.shiftedDate;
        isEarlyPayday = targetWithShift.isShifted;
        salaryAmount = 10000000.0; // Default sample salary nominal
        title = 'Monthly Salary Inflow';
      }
    }

    // Days difference calculation
    final daysRemaining = targetDate.difference(today).inDays;

    // Daily safe-to-spend runway calculation
    double? dailySafeRunRate;
    if (safeToSpend != null && safeToSpend > 0) {
      final daysDivisor = math.max(1, daysRemaining);
      dailySafeRunRate = safeToSpend / daysDivisor;
    }

    return PaydayProximityInfo(
      paydayDate: targetDate,
      originalScheduledDate: originalDate,
      daysRemaining: daysRemaining,
      isEarlyPayday: isEarlyPayday,
      anticipatedSalaryAmount: salaryAmount,
      safeToSpendBuffer: safeToSpend,
      dailySafeRunRate: dailySafeRunRate,
      obligationTitle: title,
    );
  }

  /// Calculates target date and shifts to preceding Friday if falling on a weekend.
  static ({DateTime originalDate, DateTime shiftedDate, bool isShifted})
      _computeTargetDateWithShift(
    int year,
    int month,
    int day,
    bool autoShift,
  ) {
    // Clamp day to max days in month (e.g. Feb 28/29)
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final clampedDay = math.min(day, daysInMonth);
    final original = DateTime(year, month, clampedDay);

    if (!autoShift) {
      return (
        originalDate: original,
        shiftedDate: original,
        isShifted: false,
      );
    }

    if (original.weekday == DateTime.saturday) {
      final shifted = original.subtract(const Duration(days: 1));
      return (
        originalDate: original,
        shiftedDate: shifted,
        isShifted: true,
      );
    } else if (original.weekday == DateTime.sunday) {
      final shifted = original.subtract(const Duration(days: 2));
      return (
        originalDate: original,
        shiftedDate: shifted,
        isShifted: true,
      );
    }

    return (
      originalDate: original,
      shiftedDate: original,
      isShifted: false,
    );
  }
}
