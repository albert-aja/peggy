import 'package:flutter/material.dart';
import 'package:peggy/data/models/expense_group.dart';
import 'package:peggy/data/models/transaction.dart';

/// Pure domain entity representing a group expense / collection.
class ExpenseGroupEntity {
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

  const ExpenseGroupEntity({
    required this.id,
    this.userId = '',
    required this.name,
    this.description,
    this.targetBudget,
    this.iconCode = 0xe2a3,
    this.colorValue = 0xFF1976D2,
    this.transactionIds = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  IconData get icon => IconData(iconCode, fontFamily: 'MaterialIcons');
  Color get color => Color(colorValue);

  /// Business rules
  int get transactionCount => transactionIds.length;
  bool get hasTargetBudget => targetBudget != null && targetBudget! > 0;

  double calculateSpent(List<Transaction> allTransactions) {
    if (transactionIds.isEmpty) return 0.0;
    final idSet = transactionIds.toSet();
    return allTransactions
        .where((t) => idSet.contains(t.id) && t.type == TransactionType.expense && !t.isDeleted)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double budgetProgress(List<Transaction> allTransactions) {
    if (!hasTargetBudget) return 0.0;
    return calculateSpent(allTransactions) / targetBudget!;
  }

  bool isOverBudget(List<Transaction> allTransactions) {
    if (!hasTargetBudget) return false;
    return calculateSpent(allTransactions) > targetBudget!;
  }

  ExpenseGroup toModel() {
    return ExpenseGroup(
      id: id,
      userId: userId,
      name: name,
      description: description,
      targetBudget: targetBudget,
      iconCode: iconCode,
      colorValue: colorValue,
      transactionIds: transactionIds,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory ExpenseGroupEntity.fromModel(ExpenseGroup model) {
    return ExpenseGroupEntity(
      id: model.id,
      userId: model.userId,
      name: model.name,
      description: model.description,
      targetBudget: model.targetBudget,
      iconCode: model.iconCode,
      colorValue: model.colorValue,
      transactionIds: model.transactionIds,
      createdAt: model.createdAt,
      updatedAt: model.updatedAt,
    );
  }

  ExpenseGroupEntity copyWith({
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
    return ExpenseGroupEntity(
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
}
