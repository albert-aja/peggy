/// Domain models for Peggy AI Suite (Chat, Diagnostics, OCR, Natural Language Parsing)
library;

class ChatMessage {
  final String id;
  final String role; // 'user' | 'model' | 'system'
  final String text;
  final DateTime timestamp;
  final bool isError;
  final TransactionDraft? actionDraft;

  ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.timestamp,
    this.isError = false,
    this.actionDraft,
  });

  bool get isUser => role == 'user';
}

/// Extracted transaction draft from natural language prompt or receipt
class TransactionDraft {
  final String? title;
  final double? amount;
  final String? category;
  final String? pocketName;
  final String? pocketId;
  final DateTime? date;
  final String? notes;

  TransactionDraft({
    this.title,
    this.amount,
    this.category,
    this.pocketName,
    this.pocketId,
    this.date,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
        'title': title,
        'amount': amount,
        'category': category,
        'pocketName': pocketName,
        'pocketId': pocketId,
        'date': date?.toIso8601String(),
        'notes': notes,
      };
}

/// Structured financial diagnostic from AI
class AiDiagnosticsResult {
  final String healthScoreLabel; // 'Optimal' | 'Balanced' | 'Attention Needed' | 'Critical'
  final String summary;
  final List<String> positiveHighlights;
  final List<String> riskWarnings;
  final List<String> actionableAdvice;
  final List<SpendingAnomaly> anomalies;
  final DateTime generatedAt;
  final bool isFromCloudAi;

  AiDiagnosticsResult({
    required this.healthScoreLabel,
    required this.summary,
    required this.positiveHighlights,
    required this.riskWarnings,
    required this.actionableAdvice,
    required this.anomalies,
    required this.generatedAt,
    this.isFromCloudAi = false,
  });
}

/// Anomaly detected by the diagnostic engine
class SpendingAnomaly {
  final String category;
  final String description;
  final double changePercentage;
  final String severity; // 'info' | 'warning' | 'alert'

  SpendingAnomaly({
    required this.category,
    required this.description,
    required this.changePercentage,
    required this.severity,
  });
}

/// Context passed to AI prompts for personalized reasoning
class FinancialContext {
  final double totalIncome;
  final double totalExpense;
  final double netSavings;
  final String currencySymbol;
  final Map<String, double> categorySpending;
  final List<String> pocketBalances;
  final List<String> recentTransactions;
  final DateTime month;

  FinancialContext({
    required this.totalIncome,
    required this.totalExpense,
    required this.netSavings,
    required this.currencySymbol,
    required this.categorySpending,
    required this.pocketBalances,
    required this.recentTransactions,
    required this.month,
  });

  String toPromptContext() {
    final buffer = StringBuffer();
    buffer.writeln('=== USER FINANCIAL CONTEXT ===');
    buffer.writeln('Month: ${month.year}-${month.month.toString().padLeft(2, '0')}');
    buffer.writeln('Total Income: $currencySymbol ${totalIncome.toStringAsFixed(0)}');
    buffer.writeln('Total Expense: $currencySymbol ${totalExpense.toStringAsFixed(0)}');
    buffer.writeln('Net Savings: $currencySymbol ${netSavings.toStringAsFixed(0)}');
    
    if (categorySpending.isNotEmpty) {
      buffer.writeln('Top Category Spending:');
      categorySpending.forEach((cat, amt) {
        buffer.writeln(' - $cat: $currencySymbol ${amt.toStringAsFixed(0)}');
      });
    }

    if (pocketBalances.isNotEmpty) {
      buffer.writeln('Active Pockets:');
      for (final p in pocketBalances) {
        buffer.writeln(' - $p');
      }
    }

    if (recentTransactions.isNotEmpty) {
      buffer.writeln('Recent Transactions:');
      for (final tx in recentTransactions.take(8)) {
        buffer.writeln(' - $tx');
      }
    }
    buffer.writeln('==============================');
    return buffer.toString();
  }
}
