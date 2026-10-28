import 'package:peggy/data/models/calendar_activity.dart';
import 'package:peggy/data/models/financial_obligation.dart';

enum BillState { active, paused, cancelled, expired }

class BillPrice {
  final double amount;
  final String effectiveDate;
  final String recordedAt;
  const BillPrice(this.amount, this.effectiveDate, this.recordedAt);
}

class BillContract {
  final String id;
  final String currency;
  final BillState state;
  final List<FinancialObligation> occurrences;
  final List<BillPrice> prices;

  const BillContract({
    required this.id,
    required this.currency,
    required this.state,
    required this.occurrences,
    required this.prices,
  });

  FinancialObligation get template => occurrences.first;
  double amountAt(DateTime date) {
    final day = billDate(date);
    var amount = template.amount;
    for (final price in prices) {
      if (price.effectiveDate.compareTo(day) <= 0) amount = price.amount;
    }
    return amount;
  }

  double monthlyEquivalent(DateTime date) {
    if (state != BillState.active) return 0;
    final rule = template.recurrenceRule;
    if (rule == null) return 0;
    final periods = switch (rule.freq) {
      RecurrenceFreq.daily => 365 / 12,
      RecurrenceFreq.weekly => 52 / 12,
      RecurrenceFreq.monthly => 1.0,
      RecurrenceFreq.yearly => 1 / 12,
    };
    return amountAt(date) * periods / rule.interval;
  }
}

String billDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

bool isUnresolvedBill(FinancialObligation ob) =>
    !ob.isFulfilled && !ob.isCancelled && !ob.isSkipped;

/// Recompute from the original anchor, never from a clamped February date.
DateTime billOccurrenceDate(
  DateTime anchor,
  RecurrenceRule rule,
  int position,
) {
  if (rule.interval < 1 || position < 0) {
    throw ArgumentError('Invalid recurrence');
  }
  final step = rule.interval * position;
  if (rule.freq == RecurrenceFreq.daily || rule.freq == RecurrenceFreq.weekly) {
    return DateTime(
      anchor.year,
      anchor.month,
      anchor.day + step * (rule.freq == RecurrenceFreq.weekly ? 7 : 1),
    );
  }
  final month = DateTime(
    anchor.year + (rule.freq == RecurrenceFreq.yearly ? step : 0),
    anchor.month + (rule.freq == RecurrenceFreq.monthly ? step : 0),
  );
  final last = DateTime(month.year, month.month + 1, 0).day;
  return DateTime(
    month.year,
    month.month,
    anchor.day > last ? last : anchor.day,
  );
}
