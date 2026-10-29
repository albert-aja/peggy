import 'dart:math' as math;

import 'package:peggy/domain/models/future_projection.dart';

/// Deterministic event-date projection. This service never writes financial data.
class FutureBalanceProjectionService {
  FutureBalanceProjection calculate({
    required DateTime startDate,
    required DateTime targetDate,
    required double startingBalance,
    double reserve = 0,
    required List<FinancialProjectionEvent> events,
    ProjectionDataQuality dataQuality = ProjectionDataQuality.personalized,
    List<String> warnings = const [],
  }) {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final target = DateTime(targetDate.year, targetDate.month, targetDate.day);
    if (target.isBefore(start)) {
      throw ArgumentError.value(
        targetDate,
        'targetDate',
        'Must not precede startDate',
      );
    }

    final included =
        events.where((event) {
          final day = DateTime(
            event.date.year,
            event.date.month,
            event.date.day,
          );
          return !day.isBefore(start) && !day.isAfter(target);
        }).toList()..sort((a, b) {
          final byDate = a.date.compareTo(b.date);
          if (byDate != 0) return byDate;
          // Same-day outflows apply before inflows for a conservative balance floor.
          return a.amount.compareTo(b.amount);
        });

    final byDay = <DateTime, List<FinancialProjectionEvent>>{};
    for (final event in included) {
      final day = DateTime(event.date.year, event.date.month, event.date.day);
      byDay.putIfAbsent(day, () => []).add(event);
    }

    var expectedBalance = startingBalance;
    var certainBalance = startingBalance;
    var inflows = 0.0;
    var outflows = 0.0;
    final timeline = <ProjectedBalancePoint>[
      ProjectedBalancePoint(
        date: start,
        expectedBalance: expectedBalance,
        balanceWithoutUncertainInflows: certainBalance,
      ),
    ];

    for (final entry in byDay.entries) {
      for (final event in entry.value) {
        expectedBalance += event.amount;
        if (!event.uncertain || !event.isInflow) {
          certainBalance += event.amount;
        }
        if (event.isInflow) {
          inflows += event.amount;
        } else {
          outflows += event.amount.abs();
        }
      }
      timeline.add(
        ProjectedBalancePoint(
          date: entry.key,
          expectedBalance: expectedBalance,
          balanceWithoutUncertainInflows: certainBalance,
        ),
      );
    }

    final safeReserve = math.max(0.0, reserve);
    return FutureBalanceProjection(
      startDate: start,
      targetDate: target,
      startingBalance: startingBalance,
      reserve: safeReserve,
      expectedBalance: expectedBalance,
      balanceWithoutUncertainInflows: certainBalance,
      expectedInflows: inflows,
      expectedOutflows: outflows,
      availableAfterReserve: math.max(0.0, expectedBalance - safeReserve),
      dataQuality: dataQuality,
      events: List.unmodifiable(included),
      timeline: List.unmodifiable(timeline),
      warnings: List.unmodifiable(warnings),
    );
  }
}
