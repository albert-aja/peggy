import 'dart:typed_data';

enum ExportFormat {
  csv,
  pdf,
  excel,
  json,
}

extension ExportFormatExt on ExportFormat {
  String get displayName {
    switch (this) {
      case ExportFormat.csv:
        return 'CSV Spreadsheet';
      case ExportFormat.pdf:
        return 'PDF Bank Statement';
      case ExportFormat.excel:
        return 'Excel Workbook (.xlsx)';
      case ExportFormat.json:
        return 'JSON Data';
    }
  }

  String get extensionName {
    switch (this) {
      case ExportFormat.csv:
        return 'csv';
      case ExportFormat.pdf:
        return 'pdf';
      case ExportFormat.excel:
        return 'xlsx';
      case ExportFormat.json:
        return 'json';
    }
  }

  String get mimeType {
    switch (this) {
      case ExportFormat.csv:
        return 'text/csv';
      case ExportFormat.pdf:
        return 'application/pdf';
      case ExportFormat.excel:
        return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
      case ExportFormat.json:
        return 'application/json';
    }
  }
}

class StatementFilter {
  final DateTime? month;
  final DateTime? startDate;
  final DateTime? endDate;
  final int? pocketId;
  final String? type; // 'all', 'income', 'expense'
  final bool includeVoided;

  const StatementFilter({
    this.month,
    this.startDate,
    this.endDate,
    this.pocketId,
    this.type = 'all',
    this.includeVoided = false,
  });

  StatementFilter copyWith({
    DateTime? month,
    DateTime? startDate,
    DateTime? endDate,
    int? pocketId,
    String? type,
    bool? includeVoided,
  }) {
    return StatementFilter(
      month: month ?? this.month,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      pocketId: pocketId ?? this.pocketId,
      type: type ?? this.type,
      includeVoided: includeVoided ?? this.includeVoided,
    );
  }
}

class StatementSummary {
  final String statementId;
  final String period;
  final DateTime generatedAt;
  final double openingBalance;
  final double totalIncome;
  final double totalExpense;
  final double netSavings;
  final double savingsRate;
  final double closingBalance;
  final int transactionCount;
  final int incomeCount;
  final int expenseCount;
  final Map<String, double> categoryBreakdown;
  final Map<String, double> pocketBreakdown;

  const StatementSummary({
    required this.statementId,
    required this.period,
    required this.generatedAt,
    required this.openingBalance,
    required this.totalIncome,
    required this.totalExpense,
    required this.netSavings,
    required this.savingsRate,
    required this.closingBalance,
    required this.transactionCount,
    required this.incomeCount,
    required this.expenseCount,
    this.categoryBreakdown = const {},
    this.pocketBreakdown = const {},
  });

  factory StatementSummary.fromJson(Map<String, dynamic> json) {
    Map<String, double> catMap = {};
    if (json['categoryBreakdown'] is Map) {
      (json['categoryBreakdown'] as Map).forEach((k, v) {
        catMap[k.toString()] = (v as num).toDouble();
      });
    }

    Map<String, double> pockMap = {};
    if (json['pocketBreakdown'] is Map) {
      (json['pocketBreakdown'] as Map).forEach((k, v) {
        pockMap[k.toString()] = (v as num).toDouble();
      });
    }

    return StatementSummary(
      statementId: json['statementId']?.toString() ?? 'STMT-UNKNOWN',
      period: json['period']?.toString() ?? 'CURRENT MONTH',
      generatedAt: json['generatedAt'] != null
          ? DateTime.tryParse(json['generatedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      openingBalance: (json['openingBalance'] as num?)?.toDouble() ?? 0.0,
      totalIncome: (json['totalIncome'] as num?)?.toDouble() ?? 0.0,
      totalExpense: (json['totalExpense'] as num?)?.toDouble() ?? 0.0,
      netSavings: (json['netSavings'] as num?)?.toDouble() ?? 0.0,
      savingsRate: (json['savingsRate'] as num?)?.toDouble() ?? 0.0,
      closingBalance: (json['closingBalance'] as num?)?.toDouble() ?? 0.0,
      transactionCount: (json['transactionCount'] as num?)?.toInt() ?? 0,
      incomeCount: (json['incomeCount'] as num?)?.toInt() ?? 0,
      expenseCount: (json['expenseCount'] as num?)?.toInt() ?? 0,
      categoryBreakdown: catMap,
      pocketBreakdown: pockMap,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'statementId': statementId,
      'period': period,
      'generatedAt': generatedAt.toIso8601String(),
      'openingBalance': openingBalance,
      'totalIncome': totalIncome,
      'totalExpense': totalExpense,
      'netSavings': netSavings,
      'savingsRate': savingsRate,
      'closingBalance': closingBalance,
      'transactionCount': transactionCount,
      'incomeCount': incomeCount,
      'expenseCount': expenseCount,
      'categoryBreakdown': categoryBreakdown,
      'pocketBreakdown': pocketBreakdown,
    };
  }
}

class ExportResult {
  final ExportFormat format;
  final String fileName;
  final Uint8List bytes;
  final String? textContent;
  final int recordCount;
  final DateTime generatedAt;

  const ExportResult({
    required this.format,
    required this.fileName,
    required this.bytes,
    this.textContent,
    required this.recordCount,
    required this.generatedAt,
  });

  int get byteLength => bytes.length;
}
