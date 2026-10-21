import 'package:flutter/material.dart';
import 'package:peggy/data/models/transaction.dart';

/// Represents a themed expense collection (e.g. Vacation, Wedding, Renovation)
/// with optional budget tracking and transaction association.
class ExpenseGroup {
  final String id;
  final String userId;
  final String name;
  final String? description;
  final double? targetBudget;
  final int iconCode;
  final int colorValue;
  final List<String> transactionIds;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ExpenseGroup({
    required this.id,
    this.userId = '',
    required this.name,
    this.description,
    this.targetBudget,
    this.iconCode = 0xe2a3, // Icons.flight default
    this.colorValue = 0xFF1976D2, // Colors.blue default
    this.transactionIds = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  IconData get icon => IconData(iconCode, fontFamily: 'MaterialIcons');
  Color get color => Color(colorValue);

  /// Calculate total spent from assigned transactions
  double calculateSpent(List<Transaction> allTransactions) {
    if (transactionIds.isEmpty) return 0.0;
    final idSet = transactionIds.toSet();
    return allTransactions
        .where((t) => idSet.contains(t.id) && t.type == TransactionType.expense && !t.isDeleted)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  /// Progress ratio towards target budget [0.0 - 1.0+]
  double budgetProgress(List<Transaction> allTransactions) {
    if (targetBudget == null || targetBudget! <= 0) return 0.0;
    return calculateSpent(allTransactions) / targetBudget!;
  }

  /// Filter all transactions belonging to this group
  List<Transaction> getGroupTransactions(List<Transaction> allTransactions) {
    final idSet = transactionIds.toSet();
    return allTransactions
        .where((t) => idSet.contains(t.id) && !t.isDeleted)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  ExpenseGroup copyWith({
    String? id,
    String? userId,
    String? name,
    String? description,
    double? targetBudget,
    int? iconCode,
    int? colorValue,
    List<String>? transactionIds,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ExpenseGroup(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      description: description ?? this.description,
      targetBudget: targetBudget ?? this.targetBudget,
      iconCode: iconCode ?? this.iconCode,
      colorValue: colorValue ?? this.colorValue,
      transactionIds: transactionIds ?? this.transactionIds,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'description': description,
      'target_budget': targetBudget,
      'icon_code': iconCode,
      'color_value': colorValue,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory ExpenseGroup.fromMap(Map<String, dynamic> map, {List<String>? transactionIds}) {
    return ExpenseGroup(
      id: map['id'] as String,
      userId: (map['user_id'] ?? '').toString(),
      name: map['name'] as String,
      description: map['description'] as String?,
      targetBudget: map['target_budget'] != null ? (map['target_budget'] as num).toDouble() : null,
      iconCode: (map['icon_code'] as num?)?.toInt() ?? 0xe2a3,
      colorValue: (map['color_value'] as num?)?.toInt() ?? 0xFF1976D2,
      transactionIds: transactionIds ?? const [],
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'description': description,
      'target_budget': targetBudget,
      'icon_code': iconCode,
      'color_value': colorValue,
      'transaction_ids': transactionIds,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory ExpenseGroup.fromJson(Map<String, dynamic> json) {
    return ExpenseGroup(
      id: json['id'] as String,
      userId: (json['user_id'] ?? '').toString(),
      name: json['name'] as String,
      description: json['description'] as String?,
      targetBudget: json['target_budget'] != null ? (json['target_budget'] as num).toDouble() : null,
      iconCode: (json['icon_code'] as num?)?.toInt() ?? 0xe2a3,
      colorValue: (json['color_value'] as num?)?.toInt() ?? 0xFF1976D2,
      transactionIds: (json['transaction_ids'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [],
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }
}
