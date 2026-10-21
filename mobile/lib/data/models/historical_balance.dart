import 'package:intl/intl.dart';

/// Historical coverage status representing the integrity of past financial points.
enum HistoricalCoverageStatus {
  complete,
  reconstructedPartial,
  unavailable;

  static HistoricalCoverageStatus fromString(String? val) {
    if (val == null) return HistoricalCoverageStatus.complete;
    switch (val.toUpperCase()) {
      case 'COMPLETE':
        return HistoricalCoverageStatus.complete;
      case 'RECONSTRUCTED_PARTIAL':
        return HistoricalCoverageStatus.reconstructedPartial;
      case 'UNAVAILABLE':
        return HistoricalCoverageStatus.unavailable;
      default:
        return HistoricalCoverageStatus.complete;
    }
  }

  String get displayName {
    switch (this) {
      case HistoricalCoverageStatus.complete:
        return 'Authoritative Ledger';
      case HistoricalCoverageStatus.reconstructedPartial:
        return 'Reconstructed Ledger';
      case HistoricalCoverageStatus.unavailable:
        return 'Unavailable History';
    }
  }
}

/// Single historical balance point at the end of a given business date.
class HistoricalBalancePoint {
  final DateTime date;
  final double balance;
  final String currency;
  final HistoricalCoverageStatus coverageStatus;
  final int transactionCount;
  final double netChange;

  HistoricalBalancePoint({
    required this.date,
    required this.balance,
    required this.currency,
    required this.coverageStatus,
    this.transactionCount = 0,
    this.netChange = 0.0,
  });

  factory HistoricalBalancePoint.fromJson(Map<String, dynamic> json) {
    return HistoricalBalancePoint(
      date: DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime.now(),
      balance: (json['balance'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency']?.toString() ?? 'IDR',
      coverageStatus: HistoricalCoverageStatus.fromString(json['coverageStatus']?.toString()),
      transactionCount: (json['transactionCount'] as num?)?.toInt() ?? 0,
      netChange: (json['netChange'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// Chronological historical balance series for a pocket or entire portfolio.
class HistoricalBalanceSeries {
  final String? pocketId;
  final String pocketName;
  final String currency;
  final DateTime from;
  final DateTime to;
  final String interval;
  final double startingBalance;
  final double endingBalance;
  final double netChange;
  final double percentageChange;
  final HistoricalCoverageStatus overallCoverage;
  final bool reconstructionPending;
  final List<HistoricalBalancePoint> series;

  HistoricalBalanceSeries({
    this.pocketId,
    required this.pocketName,
    required this.currency,
    required this.from,
    required this.to,
    required this.interval,
    required this.startingBalance,
    required this.endingBalance,
    required this.netChange,
    required this.percentageChange,
    required this.overallCoverage,
    required this.reconstructionPending,
    required this.series,
  });

  factory HistoricalBalanceSeries.fromJson(Map<String, dynamic> json) {
    return HistoricalBalanceSeries(
      pocketId: json['pocketId']?.toString(),
      pocketName: json['pocketName']?.toString() ?? 'Balance History',
      currency: json['currency']?.toString() ?? 'IDR',
      from: DateTime.tryParse(json['from']?.toString() ?? '') ?? DateTime.now(),
      to: DateTime.tryParse(json['to']?.toString() ?? '') ?? DateTime.now(),
      interval: json['interval']?.toString() ?? 'day',
      startingBalance: (json['startingBalance'] as num?)?.toDouble() ?? 0.0,
      endingBalance: (json['endingBalance'] as num?)?.toDouble() ?? 0.0,
      netChange: (json['netChange'] as num?)?.toDouble() ?? 0.0,
      percentageChange: (json['percentageChange'] as num?)?.toDouble() ?? 0.0,
      overallCoverage: HistoricalCoverageStatus.fromString(json['overallCoverage']?.toString()),
      reconstructionPending: json['reconstructionPending'] as bool? ?? false,
      series: (json['series'] as List<dynamic>?)
              ?.map((p) => HistoricalBalancePoint.fromJson(p as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

/// Opening balance configuration model.
class PocketOpeningBalanceModel {
  final String? id;
  final String pocketId;
  final double amount;
  final String currency;
  final DateTime effectiveDate;
  final String? notes;

  PocketOpeningBalanceModel({
    this.id,
    required this.pocketId,
    required this.amount,
    required this.currency,
    required this.effectiveDate,
    this.notes,
  });

  factory PocketOpeningBalanceModel.fromJson(Map<String, dynamic> json) {
    return PocketOpeningBalanceModel(
      id: json['id']?.toString(),
      pocketId: json['pocketId']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency']?.toString() ?? 'IDR',
      effectiveDate: DateTime.tryParse(json['effectiveDate']?.toString() ?? '') ?? DateTime.now(),
      notes: json['notes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'amount': amount,
        'currency': currency,
        'effectiveDate': DateFormat('yyyy-MM-dd').format(effectiveDate),
        'notes': notes,
      };
}
