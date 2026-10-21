import 'package:peggy/data/models/expense_group.dart';

/// Abstract contract for expense group persistence and transaction linking.
abstract class IExpenseGroupRepository {
  /// Retrieve all expense groups for a user
  Future<List<ExpenseGroup>> getGroups(String userId);

  /// Retrieve a specific group by ID
  Future<ExpenseGroup?> getGroupById(String id);

  /// Create a new expense group
  Future<void> saveGroup(ExpenseGroup group);

  /// Update an existing expense group
  Future<void> updateGroup(ExpenseGroup group);

  /// Delete an expense group and its transaction links
  Future<void> deleteGroup(String id);

  /// Add a transaction to an expense group
  Future<void> addTransactionToGroup(String groupId, String transactionId);

  /// Remove a transaction from an expense group
  Future<void> removeTransactionFromGroup(String groupId, String transactionId);

  /// Get transaction IDs belonging to a group
  Future<List<String>> getGroupTransactionIds(String groupId);
}
