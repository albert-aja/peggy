import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/transaction.dart';

class ReconciliationDiagnosis {
  final Pocket pocket;
  final double actualBalance;
  final double recordedBalance;
  final double discrepancy; // actualBalance - recordedBalance
  final List<Transaction> potentialDuplicates;
  final List<Transaction> recentTransactions;

  const ReconciliationDiagnosis({
    required this.pocket,
    required this.actualBalance,
    required this.recordedBalance,
    required this.discrepancy,
    required this.potentialDuplicates,
    required this.recentTransactions,
  });

  bool get isBalanced => discrepancy.abs() < 0.01;
  bool get hasDiscrepancy => !isBalanced;
  bool get isBankHigher => discrepancy > 0.009;
  bool get isBankLower => discrepancy < -0.009;

  /// Absolute discrepancy amount
  double get discrepancyMagnitude => discrepancy.abs();

  /// Suggested transaction type if this discrepancy was caused by a missing transaction:
  /// - If bank has higher balance (discrepancy > 0): user is missing an income/refund
  /// - If bank has lower balance (discrepancy < 0): user is missing an expense/charge/fee
  TransactionType get suggestedTransactionType =>
      isBankHigher ? TransactionType.income : TransactionType.expense;

  /// Suggested description / note
  String get suggestedResolutionNote {
    if (isBalanced) {
      return 'Balances matched perfectly at ${pocket.currency} ${actualBalance.toStringAsFixed(0)}.';
    }
    if (isBankHigher) {
      return 'Bank has ${pocket.currency} ${discrepancyMagnitude.toStringAsFixed(0)} more than recorded. Possible unlogged income, refund, or lower opening balance.';
    } else {
      return 'Bank has ${pocket.currency} ${discrepancyMagnitude.toStringAsFixed(0)} less than recorded. Possible unlogged expense, bank fee, or duplicate entry.';
    }
  }
}
