import 'package:peggy/data/models/transaction.dart';

/// Represents a single parsed row / line from a bank statement or mutasi.
class StatementRow {
  final String id;
  final DateTime date;
  final String description;
  final double amount;
  final TransactionType type; // expense (debit) or income (credit)
  final double? balance; // running balance if available in statement
  final String? referenceNo;
  final String rawLine;
  final String? rawDescription; // Original uncleaned bank statement description
  String categoryId; // auto-suggested or user-modified category id
  bool isSelected; // whether this row will be imported
  bool isDuplicate; // whether it matches an existing transaction
  String? duplicateReason;
  Transaction? matchedTransaction;

  StatementRow({
    required this.id,
    required this.date,
    required this.description,
    this.rawDescription,
    required this.amount,
    required this.type,
    this.balance,
    this.referenceNo,
    required this.rawLine,
    this.categoryId = 'other',
    this.isSelected = true,
    this.isDuplicate = false,
    this.duplicateReason,
    this.matchedTransaction,
  });

  /// Check whether Smart Merchant Normalizer modified the bank text
  bool get wasCleaned => rawDescription != null && rawDescription!.trim() != description.trim();

  /// Returns original description before smart normalization
  String get originalDescription => rawDescription ?? description;

  StatementRow copyWith({
    String? id,
    DateTime? date,
    String? description,
    String? rawDescription,
    double? amount,
    TransactionType? type,
    double? balance,
    String? referenceNo,
    String? rawLine,
    String? categoryId,
    bool? isSelected,
    bool? isDuplicate,
    String? duplicateReason,
    Transaction? matchedTransaction,
  }) {
    return StatementRow(
      id: id ?? this.id,
      date: date ?? this.date,
      description: description ?? this.description,
      rawDescription: rawDescription ?? this.rawDescription,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      balance: balance ?? this.balance,
      referenceNo: referenceNo ?? this.referenceNo,
      rawLine: rawLine ?? this.rawLine,
      categoryId: categoryId ?? this.categoryId,
      isSelected: isSelected ?? this.isSelected,
      isDuplicate: isDuplicate ?? this.isDuplicate,
      duplicateReason: duplicateReason ?? this.duplicateReason,
      matchedTransaction: matchedTransaction ?? this.matchedTransaction,
    );
  }
}

/// Represents the overall result of parsing an e-statement file or text.
class ParsedStatement {
  final String bankName; // e.g. BCA, Mandiri, BRI, BNI, BSI, Jago, Generic
  final String? accountNumber;
  final String? accountHolder;
  final DateTime? startDate;
  final DateTime? endDate;
  final double? startingBalance;
  final double? endingBalance;
  final List<StatementRow> rows;

  ParsedStatement({
    required this.bankName,
    this.accountNumber,
    this.accountHolder,
    this.startDate,
    this.endDate,
    this.startingBalance,
    this.endingBalance,
    required this.rows,
  });

  /// Total Debit (Expenses / Outflow)
  double get totalDebit {
    return rows
        .where((r) => r.type == TransactionType.expense)
        .fold(0.0, (sum, r) => sum + r.amount);
  }

  /// Total Credit (Income / Inflow)
  double get totalCredit {
    return rows
        .where((r) => r.type == TransactionType.income)
        .fold(0.0, (sum, r) => sum + r.amount);
  }

  /// Count of new (non-duplicate) rows
  int get newCount => rows.where((r) => !r.isDuplicate).length;

  /// Count of duplicates detected
  int get duplicateCount => rows.where((r) => r.isDuplicate).length;

  /// Count of currently selected rows to be imported
  int get selectedCount => rows.where((r) => r.isSelected).length;

  /// Net balance change from selected rows (Credits minus Debits)
  double get netSelectedAmount {
    return rows.where((r) => r.isSelected).fold(0.0, (sum, r) {
      if (r.type == TransactionType.income) {
        return sum + r.amount;
      } else {
        return sum - r.amount;
      }
    });
  }
}
