import 'package:uuid/uuid.dart';
import 'package:peggy/data/models/expense_group.dart';
import 'package:peggy/domain/repositories/expense_group_repository.dart';
import 'package:peggy/data/datasources/local/local_expense_group_repository.dart';
import 'package:peggy/domain/services/supabase_auth_service.dart';

/// Domain service for managing Expense Groups (themed expense tracking,
/// event budgets, and transaction associations) with decoupled repository persistence.
class ExpenseGroupService {
  static final ExpenseGroupService _instance = ExpenseGroupService._internal();
  final IExpenseGroupRepository _repository;
  final SupabaseAuthService _auth = SupabaseAuthService();

  final List<ExpenseGroup> _cachedGroups = [];
  bool _initialized = false;

  factory ExpenseGroupService({IExpenseGroupRepository? repository}) {
    if (repository != null) {
      return ExpenseGroupService._custom(repository);
    }
    return _instance;
  }

  ExpenseGroupService._internal()
      : _repository = LocalExpenseGroupRepository();

  ExpenseGroupService._custom(this._repository);

  List<ExpenseGroup> get cachedGroups => List.unmodifiable(_cachedGroups);

  String get _currentUserId {
    try {
      return _auth.currentUser?.id ?? 'guest_user';
    } catch (_) {
      return 'guest_user';
    }
  }

  /// Initialize and load all groups from repository
  Future<List<ExpenseGroup>> getGroups({String? userId, bool forceReload = false}) async {
    if (_initialized && !forceReload) {
      return _cachedGroups;
    }

    final targetUserId = userId ?? _currentUserId;
    try {
      final loaded = await _repository.getGroups(targetUserId);
      _cachedGroups.clear();
      _cachedGroups.addAll(loaded);
      _initialized = true;
      return _cachedGroups;
    } catch (_) {
      return _cachedGroups;
    }
  }

  /// Get single group by ID
  Future<ExpenseGroup?> getGroupById(String id) async {
    final idx = _cachedGroups.indexWhere((g) => g.id == id);
    if (idx >= 0) return _cachedGroups[idx];

    try {
      final group = await _repository.getGroupById(id);
      if (group != null) {
        _cachedGroups.add(group);
      }
      return group;
    } catch (_) {
      return null;
    }
  }

  /// Create a new Expense Group
  Future<ExpenseGroup> createGroup({
    required String name,
    String? description,
    double? targetBudget,
    int? iconCode,
    int? colorValue,
    String? userId,
  }) async {
    final now = DateTime.now();
    final group = ExpenseGroup(
      id: const Uuid().v4(),
      userId: userId ?? _currentUserId,
      name: name,
      description: description,
      targetBudget: targetBudget,
      iconCode: iconCode ?? 0xe2a3, // Icons.flight
      colorValue: colorValue ?? 0xFF1976D2,
      transactionIds: const [],
      createdAt: now,
      updatedAt: now,
    );

    try {
      await _repository.saveGroup(group);
    } catch (_) {}

    _cachedGroups.removeWhere((g) => g.id == group.id);
    _cachedGroups.insert(0, group);
    return group;
  }

  /// Update an existing Expense Group
  Future<void> updateGroup(ExpenseGroup group) async {
    final updated = group.copyWith(updatedAt: DateTime.now());
    try {
      await _repository.updateGroup(updated);
    } catch (_) {}

    final idx = _cachedGroups.indexWhere((g) => g.id == updated.id);
    if (idx >= 0) {
      _cachedGroups[idx] = updated;
    } else {
      _cachedGroups.add(updated);
    }
  }

  /// Delete an Expense Group and its transaction mappings
  Future<void> deleteGroup(String id) async {
    try {
      await _repository.deleteGroup(id);
    } catch (_) {}

    _cachedGroups.removeWhere((g) => g.id == id);
  }

  /// Assign a transaction to an Expense Group
  Future<void> assignTransaction(String groupId, String transactionId) async {
    try {
      await _repository.addTransactionToGroup(groupId, transactionId);
    } catch (_) {}

    final idx = _cachedGroups.indexWhere((g) => g.id == groupId);
    if (idx >= 0) {
      final current = _cachedGroups[idx];
      if (!current.transactionIds.contains(transactionId)) {
        final updatedIds = [...current.transactionIds, transactionId];
        _cachedGroups[idx] = current.copyWith(transactionIds: updatedIds);
      }
    }
  }

  /// Remove a transaction from an Expense Group
  Future<void> removeTransaction(String groupId, String transactionId) async {
    try {
      await _repository.removeTransactionFromGroup(groupId, transactionId);
    } catch (_) {}

    final idx = _cachedGroups.indexWhere((g) => g.id == groupId);
    if (idx >= 0) {
      final current = _cachedGroups[idx];
      final updatedIds = current.transactionIds.where((id) => id != transactionId).toList();
      _cachedGroups[idx] = current.copyWith(transactionIds: updatedIds);
    }
  }

  /// Find all Expense Groups that contain the specified transaction
  List<ExpenseGroup> getGroupsForTransaction(String transactionId) {
    return _cachedGroups.where((g) => g.transactionIds.contains(transactionId)).toList();
  }

  /// Reset internal memory state (useful for unit testing)
  void clearMemoryForTesting() {
    _cachedGroups.clear();
    _initialized = false;
  }
}
