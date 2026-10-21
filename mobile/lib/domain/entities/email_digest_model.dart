import 'package:flutter/foundation.dart';

/// User email preferences for monthly digest and notifications.
@immutable
class UserEmailPreference {
  final int userId;
  final String email;
  final bool monthlyDigestEnabled;
  final bool budgetAlertsEnabled;
  final bool billRemindersEnabled;
  final String preferredCurrency;
  final DateTime? lastDigestSentAt;

  const UserEmailPreference({
    required this.userId,
    required this.email,
    this.monthlyDigestEnabled = true,
    this.budgetAlertsEnabled = true,
    this.billRemindersEnabled = true,
    this.preferredCurrency = 'IDR',
    this.lastDigestSentAt,
  });

  factory UserEmailPreference.fromJson(Map<String, dynamic> json) {
    return UserEmailPreference(
      userId: json['userId'] is int ? json['userId'] as int : int.tryParse(json['userId']?.toString() ?? '1') ?? 1,
      email: json['email']?.toString() ?? '',
      monthlyDigestEnabled: json['monthlyDigestEnabled'] as bool? ?? true,
      budgetAlertsEnabled: json['budgetAlertsEnabled'] as bool? ?? true,
      billRemindersEnabled: json['billRemindersEnabled'] as bool? ?? true,
      preferredCurrency: json['preferredCurrency']?.toString() ?? 'IDR',
      lastDigestSentAt: json['lastDigestSentAt'] != null
          ? DateTime.tryParse(json['lastDigestSentAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'email': email,
      'monthlyDigestEnabled': monthlyDigestEnabled,
      'budgetAlertsEnabled': budgetAlertsEnabled,
      'billRemindersEnabled': billRemindersEnabled,
      'preferredCurrency': preferredCurrency,
      'lastDigestSentAt': lastDigestSentAt?.toIso8601String(),
    };
  }

  UserEmailPreference copyWith({
    int? userId,
    String? email,
    bool? monthlyDigestEnabled,
    bool? budgetAlertsEnabled,
    bool? billRemindersEnabled,
    String? preferredCurrency,
    DateTime? lastDigestSentAt,
  }) {
    return UserEmailPreference(
      userId: userId ?? this.userId,
      email: email ?? this.email,
      monthlyDigestEnabled: monthlyDigestEnabled ?? this.monthlyDigestEnabled,
      budgetAlertsEnabled: budgetAlertsEnabled ?? this.budgetAlertsEnabled,
      billRemindersEnabled: billRemindersEnabled ?? this.billRemindersEnabled,
      preferredCurrency: preferredCurrency ?? this.preferredCurrency,
      lastDigestSentAt: lastDigestSentAt ?? this.lastDigestSentAt,
    );
  }
}

/// Category spend representation inside monthly digest.
@immutable
class CategorySpend {
  final String categoryName;
  final double amount;
  final double percentage;
  final int transactionCount;

  const CategorySpend({
    required this.categoryName,
    required this.amount,
    required this.percentage,
    required this.transactionCount,
  });

  factory CategorySpend.fromJson(Map<String, dynamic> json) {
    return CategorySpend(
      categoryName: json['categoryName']?.toString() ?? 'Uncategorized',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
      transactionCount: json['transactionCount'] as int? ?? 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'categoryName': categoryName,
      'amount': amount,
      'percentage': percentage,
      'transactionCount': transactionCount,
    };
  }
}

/// Domain model for monthly financial insight digest.
@immutable
class MonthlyDigest {
  final int? userId;
  final String? userEmail;
  final String? displayName;
  final String yearMonth;
  final String periodTitle;
  final String currency;
  final double totalIncome;
  final double totalExpense;
  final double netSavings;
  final double savingsRate;
  final List<CategorySpend> topCategories;
  final double totalBudget;
  final double budgetSpent;
  final double budgetRemaining;
  final double budgetAdherencePct;
  final String budgetStatus;
  final String? highestExpenseMerchant;
  final double? highestExpenseAmount;
  final String? highestExpenseDate;
  final int totalTransactions;
  final int financialHealthScore;
  final String financialHealthBadge;
  final String keyInsightSummary;
  final List<String> actionableTips;
  final String? htmlContent;
  final String? textContent;
  final DateTime? generatedAt;

  const MonthlyDigest({
    this.userId,
    this.userEmail,
    this.displayName,
    required this.yearMonth,
    required this.periodTitle,
    this.currency = 'IDR',
    this.totalIncome = 0.0,
    this.totalExpense = 0.0,
    this.netSavings = 0.0,
    this.savingsRate = 0.0,
    this.topCategories = const [],
    this.totalBudget = 0.0,
    this.budgetSpent = 0.0,
    this.budgetRemaining = 0.0,
    this.budgetAdherencePct = 0.0,
    this.budgetStatus = 'HEALTHY',
    this.highestExpenseMerchant,
    this.highestExpenseAmount,
    this.highestExpenseDate,
    this.totalTransactions = 0,
    this.financialHealthScore = 80,
    this.financialHealthBadge = 'Financially Resilient',
    this.keyInsightSummary = '',
    this.actionableTips = const [],
    this.htmlContent,
    this.textContent,
    this.generatedAt,
  });

  factory MonthlyDigest.fromJson(Map<String, dynamic> json) {
    final rawCats = json['topCategories'] as List<dynamic>? ?? [];
    final cats = rawCats
        .map((e) => CategorySpend.fromJson(e as Map<String, dynamic>))
        .toList();

    final rawTips = json['actionableTips'] as List<dynamic>? ?? [];
    final tips = rawTips.map((e) => e.toString()).toList();

    return MonthlyDigest(
      userId: json['userId'] as int?,
      userEmail: json['userEmail']?.toString(),
      displayName: json['displayName']?.toString(),
      yearMonth: json['yearMonth']?.toString() ?? '',
      periodTitle: json['periodTitle']?.toString() ?? 'This Month',
      currency: json['currency']?.toString() ?? 'IDR',
      totalIncome: (json['totalIncome'] as num?)?.toDouble() ?? 0.0,
      totalExpense: (json['totalExpense'] as num?)?.toDouble() ?? 0.0,
      netSavings: (json['netSavings'] as num?)?.toDouble() ?? 0.0,
      savingsRate: (json['savingsRate'] as num?)?.toDouble() ?? 0.0,
      topCategories: cats,
      totalBudget: (json['totalBudget'] as num?)?.toDouble() ?? 0.0,
      budgetSpent: (json['budgetSpent'] as num?)?.toDouble() ?? 0.0,
      budgetRemaining: (json['budgetRemaining'] as num?)?.toDouble() ?? 0.0,
      budgetAdherencePct: (json['budgetAdherencePct'] as num?)?.toDouble() ?? 0.0,
      budgetStatus: json['budgetStatus']?.toString() ?? 'HEALTHY',
      highestExpenseMerchant: json['highestExpenseMerchant']?.toString(),
      highestExpenseAmount: (json['highestExpenseAmount'] as num?)?.toDouble(),
      highestExpenseDate: json['highestExpenseDate']?.toString(),
      totalTransactions: json['totalTransactions'] as int? ?? 0,
      financialHealthScore: json['financialHealthScore'] as int? ?? 80,
      financialHealthBadge: json['financialHealthBadge']?.toString() ?? 'Financially Resilient',
      keyInsightSummary: json['keyInsightSummary']?.toString() ?? '',
      actionableTips: tips,
      htmlContent: json['htmlContent']?.toString(),
      textContent: json['textContent']?.toString(),
      generatedAt: json['generatedAt'] != null
          ? DateTime.tryParse(json['generatedAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'userEmail': userEmail,
      'displayName': displayName,
      'yearMonth': yearMonth,
      'periodTitle': periodTitle,
      'currency': currency,
      'totalIncome': totalIncome,
      'totalExpense': totalExpense,
      'netSavings': netSavings,
      'savingsRate': savingsRate,
      'topCategories': topCategories.map((c) => c.toJson()).toList(),
      'totalBudget': totalBudget,
      'budgetSpent': budgetSpent,
      'budgetRemaining': budgetRemaining,
      'budgetAdherencePct': budgetAdherencePct,
      'budgetStatus': budgetStatus,
      'highestExpenseMerchant': highestExpenseMerchant,
      'highestExpenseAmount': highestExpenseAmount,
      'highestExpenseDate': highestExpenseDate,
      'totalTransactions': totalTransactions,
      'financialHealthScore': financialHealthScore,
      'financialHealthBadge': financialHealthBadge,
      'keyInsightSummary': keyInsightSummary,
      'actionableTips': actionableTips,
      'htmlContent': htmlContent,
      'textContent': textContent,
      'generatedAt': generatedAt?.toIso8601String(),
    };
  }
}
