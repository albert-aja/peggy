import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/subpocket.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/transaction_audit_entry.dart';
import 'package:peggy/data/models/sync_outbox_item.dart';
import 'package:peggy/data/models/expense_group.dart';
import 'package:peggy/data/models/recurring_transaction.dart';
import 'package:peggy/data/models/transaction_category_split.dart';
import 'package:peggy/domain/entities/transaction_entity.dart';
import 'package:peggy/domain/entities/pocket_entity.dart';
import 'package:peggy/domain/entities/expense_group_entity.dart';
import 'package:peggy/domain/entities/recurring_rule_entity.dart';
import 'package:peggy/domain/repositories/transaction_repository.dart';
import 'package:peggy/domain/repositories/pocket_repository.dart';
import 'package:peggy/domain/repositories/expense_group_repository.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/expense_group_service.dart';

// In-memory test mock for ITransactionRepository
class MockTransactionRepository implements ITransactionRepository {
  @override
  Future<void> updateNotesBatch(List<Transaction> originals, List<Transaction> updates,
      List<SyncOutboxItem> outbox, List<TransactionAuditEntry> audit) async {
    for (final tx in updates) {
      storage.removeWhere((old) => old.id == tx.id);
      storage.add(tx);
    }
  }

  final List<Transaction> storage = [];
  final List<TransactionCategorySplit> splitStorage = [];

  @override
  Future<List<TransactionCategorySplit>> getSplitsForTransaction(String transactionId) async =>
      splitStorage.where((s) => s.transactionId == transactionId).toList();

  @override
  Future<void> saveSplits(String transactionId, List<TransactionCategorySplit> splits) async {
    splitStorage.removeWhere((s) => s.transactionId == transactionId);
    splitStorage.addAll(splits);
  }

  @override
  Future<List<Transaction>> getTransactions(
    String userId, {
    bool includeVoided = true,
    int? limit,
    int? offset,
  }) async {
    var list = storage.where((t) => includeVoided ? !t.isDeleted : (!t.isDeleted && !t.isVoided)).toList();
    if (offset != null) list = list.skip(offset).toList();
    if (limit != null) list = list.take(limit).toList();
    return list;
  }

  @override
  Future<int> getTransactionCount(String userId, {bool includeVoided = true}) async {
    return storage.where((t) => includeVoided ? !t.isDeleted : (!t.isDeleted && !t.isVoided)).length;
  }

  @override
  Future<Transaction?> getById(String id, String userId) async =>
      storage.where((t) => t.id == id && t.userId == userId).firstOrNull;

  @override
  Future<void> saveTransactionWithOutbox(
    Transaction transaction,
    SyncOutboxItem outboxItem, {
    TransactionAuditEntry? auditEntry,
  }) async {
    storage.removeWhere((t) => t.id == transaction.id);
    storage.add(transaction);
  }

  @override
  Future<void> updateTransactionWithOutbox(
    Transaction transaction,
    SyncOutboxItem outboxItem, {
    TransactionAuditEntry? auditEntry,
  }) async {
    final idx = storage.indexWhere((t) => t.id == transaction.id);
    if (idx >= 0) storage[idx] = transaction;
  }

  @override
  Future<void> deleteTransactionWithOutbox(
    String id,
    String userId,
    SyncOutboxItem outboxItem, {
    TransactionAuditEntry? auditEntry,
  }) async {
    final idx = storage.indexWhere((t) => t.id == id);
    if (idx >= 0) storage[idx] = storage[idx].copyWith(isDeleted: true);
  }

  @override
  Future<void> voidTransactionWithOutbox(
    String id,
    String userId,
    String reason,
    SyncOutboxItem outboxItem, {
    TransactionAuditEntry? auditEntry,
  }) async {
    final idx = storage.indexWhere((t) => t.id == id);
    if (idx >= 0) storage[idx] = storage[idx].copyWith(status: 'voided', correctionReason: reason);
  }

  @override
  Future<void> restoreTransactionWithOutbox(
    String id,
    String userId,
    String reason,
    SyncOutboxItem outboxItem, {
    TransactionAuditEntry? auditEntry,
  }) async {
    final idx = storage.indexWhere((t) => t.id == id);
    if (idx >= 0) storage[idx] = storage[idx].copyWith(status: 'completed', correctionReason: null);
  }

  @override
  Future<void> saveAuditEntry(TransactionAuditEntry entry) async {}

  @override
  Future<List<TransactionAuditEntry>> getAuditHistory(String transactionId) async => [];

  @override
  Future<List<TransactionAuditEntry>> getAllAuditLogs(String userId) async => [];

  @override
  Future<void> saveServerTransactions(List<Transaction> transactions) async {
    for (final tx in transactions) {
      storage.removeWhere((t) => t.id == tx.id);
      storage.add(tx);
    }
  }

  @override
  Future<List<SyncOutboxItem>> getPendingOutbox(String userId, {int limit = 50}) async => [];

  @override
  Future<void> markOutboxProcessing(List<String> operationIds) async {}

  @override
  Future<void> markOutboxProcessed(String operationId, {required String entityId, required int serverVersion}) async {}

  @override
  Future<void> markOutboxFailed(String operationId, String error) async {}

  @override
  Future<void> markOutboxFailedBatch(List<String> operationIds, String error) async {}

  @override
  Future<void> markTransactionConflict(String entityId, int serverVersion) async {}

  @override
  Future<int> getPendingCount(String userId) async => 0;

  @override
  Future<void> clearAll(String userId) async => storage.clear();
}

// In-memory test mock for IPocketRepository
class MockPocketRepository implements IPocketRepository {
  final List<Pocket> pockets = [];
  final Map<String, List<Subpocket>> subpockets = {};

  @override
  Future<List<Pocket>> getPockets(String userId) async => pockets;

  @override
  Future<Pocket?> getPocketById(String id, String userId) async =>
      pockets.where((p) => p.id == id).firstOrNull;

  @override
  Future<void> saveAllPockets(List<Pocket> newPockets, String userId) async {
    pockets..clear()..addAll(newPockets);
  }

  @override
  Future<void> savePocketWithOutbox(Pocket pocket, String userId, SyncOutboxItem outboxItem) async {
    pockets.add(pocket);
  }

  @override
  Future<void> updatePocketWithOutbox(Pocket pocket, String userId, SyncOutboxItem outboxItem) async {
    final idx = pockets.indexWhere((p) => p.id == pocket.id);
    if (idx >= 0) pockets[idx] = pocket;
  }

  @override
  Future<void> deletePocketWithOutbox(String id, String userId, SyncOutboxItem? outboxItem) async {
    pockets.removeWhere((p) => p.id == id);
  }

  @override
  Future<void> deletePocket(String id, String userId) async {
    pockets.removeWhere((p) => p.id == id);
  }

  @override
  Future<List<Subpocket>> getSubpockets(String pocketId) async => subpockets[pocketId] ?? [];

  @override
  Future<List<Subpocket>> getAllSubpockets() async {
    final list = <Subpocket>[];
    for (final s in subpockets.values) {
      list.addAll(s);
    }
    return list;
  }

  @override
  Future<List<Subpocket>> getOrphanSubpockets(List<String> validPocketIds) async {
    final list = <Subpocket>[];
    for (final entry in subpockets.entries) {
      if (!validPocketIds.contains(entry.key)) {
        list.addAll(entry.value);
      }
    }
    return list;
  }

  @override
  Future<void> saveSubpocket(Subpocket subpocket) async {
    final list = subpockets.putIfAbsent(subpocket.pocketId, () => []);
    list.add(subpocket);
  }

  @override
  Future<void> saveAllSubpockets(List<Subpocket> newSubs, String pocketId) async {
    subpockets[pocketId] = newSubs;
  }

  @override
  Future<void> updateSubpocket(Subpocket subpocket) async {
    final list = subpockets[subpocket.pocketId];
    if (list != null) {
      final idx = list.indexWhere((s) => s.id == subpocket.id);
      if (idx >= 0) list[idx] = subpocket;
    }
  }

  @override
  Future<void> deleteSubpocket(String id) async {
    for (final list in subpockets.values) {
      list.removeWhere((s) => s.id == id);
    }
  }

  @override
  Future<void> deleteSubpockets(List<String> ids) async {
    for (final list in subpockets.values) {
      list.removeWhere((s) => ids.contains(s.id));
    }
  }
}

// In-memory test mock for IExpenseGroupRepository
class MockExpenseGroupRepository implements IExpenseGroupRepository {
  final List<ExpenseGroup> groups = [];
  final Map<String, List<String>> txMap = {};

  @override
  Future<List<ExpenseGroup>> getGroups(String userId) async => groups;

  @override
  Future<ExpenseGroup?> getGroupById(String id) async =>
      groups.where((g) => g.id == id).firstOrNull;

  @override
  Future<void> saveGroup(ExpenseGroup group) async {
    groups.add(group);
  }

  @override
  Future<void> updateGroup(ExpenseGroup group) async {
    final idx = groups.indexWhere((g) => g.id == group.id);
    if (idx >= 0) groups[idx] = group;
  }

  @override
  Future<void> deleteGroup(String id) async {
    groups.removeWhere((g) => g.id == id);
    txMap.remove(id);
  }

  @override
  Future<void> addTransactionToGroup(String groupId, String transactionId) async {
    final list = txMap.putIfAbsent(groupId, () => []);
    if (!list.contains(transactionId)) list.add(transactionId);
  }

  @override
  Future<void> removeTransactionFromGroup(String groupId, String transactionId) async {
    txMap[groupId]?.remove(transactionId);
  }

  @override
  Future<List<String>> getGroupTransactionIds(String groupId) async => txMap[groupId] ?? [];
}

void main() {
  setUpAll(() {
    SharedPreferences.setMockInitialValues({});
    TestWidgetsFlutterBinding.ensureInitialized();
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(envString: 'API_BASE_URL=http://localhost:8080\nSUPABASE_URL=http://localhost:54321\nSUPABASE_ANON_KEY=mock-key');
  });

  group('Domain Entities Tests', () {
    test('TransactionEntity model conversion & domain getters', () {
      final now = DateTime(2026, 10, 15);
      final entity = TransactionEntity(
        id: 'tx-entity-1',
        title: 'Coffee Beans',
        amount: 85000,
        type: TransactionType.expense,
        category: 'Food',
        date: now,
        createdAt: now,
        updatedAt: now,
        attachmentUrl: 'receipt_123.jpg',
      );

      expect(entity.isExpense, isTrue);
      expect(entity.isIncome, isFalse);
      expect(entity.signedAmount, -85000);
      expect(entity.hasReceipt, isTrue);

      final model = entity.toModel();
      expect(model.id, 'tx-entity-1');
      expect(model.amount, 85000);

      final restored = TransactionEntity.fromModel(model);
      expect(restored.id, entity.id);
      expect(restored.title, entity.title);
      expect(restored.amount, entity.amount);
    });

    test('PocketEntity & SubpocketEntity domain calculations', () {
      final sub1 = SubpocketEntity(
        id: 'sub-1',
        pocketId: 'pocket-1',
        name: 'Dining',
        balance: 300000,
        targetAmount: 500000,
      );
      final sub2 = SubpocketEntity(
        id: 'sub-2',
        pocketId: 'pocket-1',
        name: 'Savings',
        balance: 200000,
        targetAmount: 200000,
      );

      expect(sub1.progressPercentage, 0.6);
      expect(sub1.isTargetReached, isFalse);
      expect(sub1.remainingToTarget, 200000);

      expect(sub2.progressPercentage, 1.0);
      expect(sub2.isTargetReached, isTrue);
      expect(sub2.remainingToTarget, 0.0);

      final pocket = PocketEntity(
        id: 'pocket-1',
        name: 'Daily Wallet',
        balance: 1000000,
        type: PocketType.cash,
        subpockets: [sub1, sub2],
      );

      expect(pocket.totalAllocated, 500000);
      expect(pocket.unallocatedBalance, 500000);
      expect(pocket.hasOverallocatedSubpockets, isFalse);

      final model = pocket.toModel();
      expect(model.name, 'Daily Wallet');
      expect(model.balance, 1000000);

      final restored = PocketEntity.fromModel(model, subpockets: [sub1, sub2]);
      expect(restored.subpockets.length, 2);
      expect(restored.totalAllocated, 500000);
    });

    test('ExpenseGroupEntity domain budget progress and overbudget detection', () {
      final now = DateTime.now();
      final group = ExpenseGroupEntity(
        id: 'group-1',
        name: 'Bandung Weekend',
        targetBudget: 1000000,
        transactionIds: ['t1', 't2'],
        createdAt: now,
        updatedAt: now,
      );

      final txs = [
        Transaction(id: 't1', title: 'Hotel', amount: 700000, type: TransactionType.expense, category: 'Travel', date: now),
        Transaction(id: 't2', title: 'Fuel', amount: 400000, type: TransactionType.expense, category: 'Transport', date: now),
      ];

      expect(group.calculateSpent(txs), 1100000);
      expect(group.budgetProgress(txs), 1.1);
      expect(group.isOverBudget(txs), isTrue);

      final model = group.toModel();
      final restored = ExpenseGroupEntity.fromModel(model);
      expect(restored.name, 'Bandung Weekend');
      expect(restored.targetBudget, 1000000);
    });

    test('RecurringRuleEntity isDue and isDueWithinHours', () {
      final now = DateTime.now();
      final dueRule = RecurringRuleEntity(
        id: 'r-1',
        title: 'Rent',
        amount: 2500000,
        type: 'expense',
        category: 'Housing',
        frequency: RecurringFrequency.monthly,
        startDate: now.subtract(const Duration(days: 35)),
        nextExecutionDate: now.subtract(const Duration(hours: 1)),
      );

      final upcomingRule = RecurringRuleEntity(
        id: 'r-2',
        title: 'Gym',
        amount: 350000,
        type: 'expense',
        category: 'Health',
        frequency: RecurringFrequency.monthly,
        startDate: now,
        nextExecutionDate: now.add(const Duration(hours: 5)),
      );

      expect(dueRule.isDue, isTrue);
      expect(upcomingRule.isDue, isFalse);
      expect(upcomingRule.isDueWithinHours(12), isTrue);
      expect(upcomingRule.isDueWithinHours(2), isFalse);
    });
  });

  group('Dependency Inversion & Abstract Repository Injection Tests', () {
    test('TransactionService injects ITransactionRepository cleanly', () async {
      final mockRepo = MockTransactionRepository();
      final service = TransactionService(repository: mockRepo);

      final tx = Transaction(
        id: 'tx-mock-1',
        title: 'Mock Book',
        amount: 120000,
        type: TransactionType.expense,
        category: 'Education',
        date: DateTime.now(),
        userId: 'test_user',
      );

      await service.addTransaction(tx);
      expect(mockRepo.storage.length, 1);
      expect(mockRepo.storage.first.title, 'Mock Book');
    });

    test('PocketService injects IPocketRepository cleanly', () async {
      final mockRepo = MockPocketRepository();
      final service = PocketService(repository: mockRepo);

      expect(service, isNotNull);
      await mockRepo.savePocketWithOutbox(
        const Pocket(id: 'p-mock', name: 'Mock Vault', balance: 500000, type: PocketType.bank),
        'test_user',
        SyncOutboxItem(
          operationId: 'op-1',
          userId: 'test_user',
          entityType: 'pocket',
          entityId: 'p-mock',
          operationType: 'CREATE',
          payload: {},
          version: 1,
        ),
      );

      final loaded = await mockRepo.getPockets('test_user');
      expect(loaded.length, 1);
      expect(loaded.first.name, 'Mock Vault');
    });

    test('ExpenseGroupService injects IExpenseGroupRepository cleanly', () async {
      final mockRepo = MockExpenseGroupRepository();
      final service = ExpenseGroupService(repository: mockRepo);

      final group = await service.createGroup(
        name: 'Conference 2026',
        targetBudget: 3000000,
        userId: 'test_user',
      );

      expect(group.name, 'Conference 2026');
      expect(mockRepo.groups.length, 1);
      expect(mockRepo.groups.first.name, 'Conference 2026');
    });
  });
}
