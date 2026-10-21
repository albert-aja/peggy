import 'package:flutter/material.dart';
import '../../gen_l10n/app_localizations.dart';
import 'transaction_type.dart';

extension TransactionTypeX on TransactionType {
  String label(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    switch (this) {
      case TransactionType.income:
        return l10n.transactionType_income;
      case TransactionType.expense:
        return l10n.transactionType_expense;
      case TransactionType.transfer:
        return l10n.transactionType_transfer;
    }
  }

  bool get hasSourcePocket {
    return this == TransactionType.expense || this == TransactionType.transfer;
  }

  bool get hasDestinationPocket {
    return this == TransactionType.income || this == TransactionType.transfer;
  }
}