import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_transaction_repository.dart';
import 'package:peggy/data/models/category.dart';
import 'package:peggy/data/models/sync_outbox_item.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/transaction_category_split.dart';
import 'package:peggy/data/models/transaction_search_filter.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/presentation/widgets/category_split_editor.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('TransactionCategorySplit Model Tests', () {
    test('serializes to and from JSON correctly', () {
      final split = TransactionCategorySplit(
        id: 'split-1',
        transactionId: 'tx-100',
        category: 'food',
        amount: 350000.0,
        note: 'Vegetables & Chicken',
        subcategoryId: 'food_groceries',
      );

      final jsonMap = split.toJson();
      expect(jsonMap['id'], 'split-1');
      expect(jsonMap['transaction_id'], 'tx-100');
      expect(jsonMap['category'], 'food');
      expect(jsonMap['amount'], 350000.0);
      expect(jsonMap['note'], 'Vegetables & Chicken');
      expect(jsonMap['subcategory_id'], 'food_groceries');

      final fromJson = TransactionCategorySplit.fromJson(jsonMap);
      expect(fromJson, equals(split));
      expect(fromJson.hashCode, split.hashCode);
    });

    test('serializes to and from SQLite map correctly', () {
      final split = TransactionCategorySplit(
        id: 'split-2',
        transactionId: 'tx-101',
        category: 'health',
        amount: 150000.0,
        note: 'Toiletries & Soap',
        subcategoryId: 'hlth_meds',
      );

      final map = split.toMap();
      expect(map['id'], 'split-2');
      expect(map['transaction_id'], 'tx-101');
      expect(map['category'], 'health');
      expect(map['amount'], 150000.0);
      expect(map['note'], 'Toiletries & Soap');

      final fromMap = TransactionCategorySplit.fromMap(map);
      expect(fromMap, equals(split));
    });

    test('copyWith updates properties properly', () {
      const split = TransactionCategorySplit(
        id: 'split-3',
        transactionId: 'tx-102',
        category: 'shopping',
        amount: 100000.0,
      );

      final updated = split.copyWith(amount: 120000.0, note: 'Snacks & drinks');
      expect(updated.id, 'split-3');
      expect(updated.amount, 120000.0);
      expect(updated.note, 'Snacks & drinks');
      expect(updated.category, 'shopping');
    });
  });

  group('Transaction with Splits Model Tests', () {
    test('computes isSplit and splitsTotal correctly', () {
      final splits = [
        const TransactionCategorySplit(
          id: 's1',
          transactionId: 'tx-supermarket',
          category: 'food',
          amount: 350000.0,
          note: 'Groceries',
        ),
        const TransactionCategorySplit(
          id: 's2',
          transactionId: 'tx-supermarket',
          category: 'health',
          amount: 150000.0,
          note: 'Toiletries',
        ),
        const TransactionCategorySplit(
          id: 's3',
          transactionId: 'tx-supermarket',
          category: 'shopping',
          amount: 100000.0,
          note: 'Snacks',
        ),
      ];

      final tx = Transaction(
        id: 'tx-supermarket',
        title: 'Supermarket Grand Lucky',
        amount: 600000.0,
        type: TransactionType.expense,
        category: 'split',
        date: DateTime(2026, 10, 25, 14, 30),
        splits: splits,
      );

      expect(tx.isSplit, isTrue);
      expect(tx.splitsTotal, 600000.0);
      expect(tx.splits!.length, 3);

      final singleTx = Transaction(
        id: 'tx-single',
        title: 'Coffee',
        amount: 50000.0,
        type: TransactionType.expense,
        category: 'food',
        date: DateTime.now(),
      );
      expect(singleTx.isSplit, isFalse);
      expect(singleTx.splitsTotal, 0.0);
    });

    test('serializes splits to SQLite map and parses back from map', () {
      final splits = [
        const TransactionCategorySplit(
          id: 's1',
          transactionId: 'tx-1',
          category: 'food',
          amount: 350000.0,
        ),
        const TransactionCategorySplit(
          id: 's2',
          transactionId: 'tx-1',
          category: 'health',
          amount: 150000.0,
        ),
      ];

      final tx = Transaction(
        id: 'tx-1',
        title: 'Department Store',
        amount: 500000.0,
        type: TransactionType.expense,
        category: 'split',
        date: DateTime(2026, 10, 25),
        splits: splits,
      );

      final map = tx.toMap();
      expect(map['splits_json'], isNotNull);
      final decodedJson = jsonDecode(map['splits_json'] as String) as List;
      expect(decodedJson.length, 2);

      final reconstructed = Transaction.fromMap(map);
      expect(reconstructed.isSplit, isTrue);
      expect(reconstructed.splits!.length, 2);
      expect(reconstructed.splits![0].category, 'food');
      expect(reconstructed.splits![0].amount, 350000.0);
      expect(reconstructed.splits![1].category, 'health');
      expect(reconstructed.splits![1].amount, 150000.0);
      expect(reconstructed.splitsTotal, 500000.0);
    });

    test('parses splits from remote backend metadata JSON', () {
      final remoteJson = {
        'id': 'tx-remote-1',
        'merchant_name': 'Hypermart Superstore',
        'amount': 600000.0,
        'transactionType': 'expense',
        'category': 'split',
        'transactionTime': '2026-10-25T10:00:00Z',
        'metadata': jsonEncode({
          'splits': [
            {'id': 'rs-1', 'category': 'food', 'amount': 350000.0, 'note': 'Groceries'},
            {'id': 'rs-2', 'category': 'health', 'amount': 150000.0, 'note': 'Toiletries'},
            {'id': 'rs-3', 'category': 'shopping', 'amount': 100000.0, 'note': 'Snacks'},
          ]
        }),
      };

      final tx = Transaction.fromJson(remoteJson);
      expect(tx.isSplit, isTrue);
      expect(tx.splits!.length, 3);
      expect(tx.splits![0].amount, 350000.0);
      expect(tx.splits![1].amount, 150000.0);
      expect(tx.splits![2].amount, 100000.0);
      expect(tx.splitsTotal, 600000.0);
    });
  });

  group('SQLite Persistence & Repository Split Tests', () {
    late AppDatabase appDatabase;
    late LocalTransactionRepository repository;

    setUp(() async {
      appDatabase = AppDatabase();
      await appDatabase.initInMemory();
      repository = LocalTransactionRepository(appDatabase: appDatabase);
    });

    tearDown(() async {
      await appDatabase.close();
    });

    test('persists split transaction to local_transactions and local_transaction_splits', () async {
      const userId = 'user-split-test';
      final splits = [
        const TransactionCategorySplit(
          id: 'sp-1',
          transactionId: 'tx-split-db',
          category: 'food',
          amount: 350000.0,
          note: 'Groceries',
        ),
        const TransactionCategorySplit(
          id: 'sp-2',
          transactionId: 'tx-split-db',
          category: 'health',
          amount: 150000.0,
          note: 'Toiletries',
        ),
        const TransactionCategorySplit(
          id: 'sp-3',
          transactionId: 'tx-split-db',
          category: 'shopping',
          amount: 100000.0,
          note: 'Snacks',
        ),
      ];

      final tx = Transaction(
        id: 'tx-split-db',
        userId: userId,
        title: 'Supermarket Bill',
        amount: 600000.0,
        type: TransactionType.expense,
        category: 'split',
        date: DateTime(2026, 10, 25),
        splits: splits,
      );

      final outboxItem = SyncOutboxItem(
        operationId: 'op-split-1',
        userId: userId,
        entityType: 'transaction',
        entityId: tx.id,
        operationType: 'CREATE',
        payload: tx.toMap(),
        version: 1,
      );

      await repository.saveTransactionWithOutbox(tx, outboxItem);

      // Verify transaction retrieval with splits
      final retrieved = await repository.getById(tx.id, userId);
      expect(retrieved, isNotNull);
      expect(retrieved!.isSplit, isTrue);
      expect(retrieved.splits!.length, 3);
      expect(retrieved.splitsTotal, 600000.0);

      // Verify relational queries from local_transaction_splits table
      final queriedSplits = await repository.getSplitsForTransaction(tx.id);
      expect(queriedSplits.length, 3);
      expect(queriedSplits[0].category, 'food');
      expect(queriedSplits[0].amount, 350000.0);

      // Verify update transaction with modified splits
      final updatedSplits = [
        const TransactionCategorySplit(
          id: 'sp-1-updated',
          transactionId: 'tx-split-db',
          category: 'food',
          amount: 400000.0,
          note: 'More Groceries',
        ),
        const TransactionCategorySplit(
          id: 'sp-2-updated',
          transactionId: 'tx-split-db',
          category: 'health',
          amount: 200000.0,
          note: 'More Toiletries',
        ),
      ];

      final updatedTx = tx.copyWith(
        amount: 600000.0,
        splits: updatedSplits,
      );

      final updateOutbox = SyncOutboxItem(
        operationId: 'op-split-2',
        userId: userId,
        entityType: 'transaction',
        entityId: tx.id,
        operationType: 'UPDATE',
        payload: updatedTx.toMap(),
        version: 2,
      );

      await repository.updateTransactionWithOutbox(updatedTx, updateOutbox);

      final updatedRetrieval = await repository.getById(tx.id, userId);
      expect(updatedRetrieval!.splits!.length, 2);
      expect(updatedRetrieval.splits![0].amount, 400000.0);

      final updatedTableSplits = await repository.getSplitsForTransaction(tx.id);
      expect(updatedTableSplits.length, 2);
      expect(updatedTableSplits[0].amount, 400000.0);
    });
  });

  group('TransactionService & Spending Apportionment Tests', () {
    test('getSpendingByCategory apportions split amounts across individual categories', () {
      final service = TransactionService();
      service.clearAll();

      final now = DateTime(2026, 10, 25);

      // Add a regular single-category transaction (e.g. Dining Out: 50.000)
      service.addCachedTransactionForTesting(Transaction(
        id: 'tx-single-1',
        title: 'Lunch',
        amount: 50000.0,
        type: TransactionType.expense,
        category: 'food',
        date: now,
      ));

      // Add a Rp 600.000 supermarket transaction split across 3 categories:
      // - Groceries: 350.000 (food)
      // - Toiletries: 150.000 (health)
      // - Snacks: 100.000 (shopping)
      service.addCachedTransactionForTesting(Transaction(
        id: 'tx-split-supermarket',
        title: 'Grand Lucky Supermarket',
        amount: 600000.0,
        type: TransactionType.expense,
        category: 'split',
        date: now,
        splits: [
          const TransactionCategorySplit(
            id: 's1',
            transactionId: 'tx-split-supermarket',
            category: 'food',
            amount: 350000.0,
            note: 'Groceries',
          ),
          const TransactionCategorySplit(
            id: 's2',
            transactionId: 'tx-split-supermarket',
            category: 'health',
            amount: 150000.0,
            note: 'Toiletries',
          ),
          const TransactionCategorySplit(
            id: 's3',
            transactionId: 'tx-split-supermarket',
            category: 'shopping',
            amount: 100000.0,
            note: 'Snacks',
          ),
        ],
      ));

      final spendingMap = service.getSpendingByCategory(now);

      // Verify that 'food' contains 50.000 (single) + 350.000 (split) = 400.000
      expect(spendingMap['food'], 400000.0);

      // Verify that 'health' received its 150.000 split portion
      expect(spendingMap['health'], 150000.0);

      // Verify that 'shopping' received its 100.000 split portion
      expect(spendingMap['shopping'], 100000.0);

      // Verify that 'split' category itself has 0.0 unapportioned spending
      expect(spendingMap.containsKey('split'), isFalse);
    });
  });

  group('TransactionSearchFilter Split Matching Tests', () {
    final splitTx = Transaction(
      id: 'tx-filter-test',
      title: 'Farmers Market Supermarket',
      amount: 600000.0,
      type: TransactionType.expense,
      category: 'split',
      date: DateTime(2026, 10, 25),
      splits: [
        const TransactionCategorySplit(
          id: 'sp-1',
          transactionId: 'tx-filter-test',
          category: 'food',
          amount: 350000.0,
          note: 'Fresh organic vegetables and steak',
        ),
        const TransactionCategorySplit(
          id: 'sp-2',
          transactionId: 'tx-filter-test',
          category: 'health',
          amount: 150000.0,
          note: 'Shampoo and sensitive toothpaste',
        ),
        const TransactionCategorySplit(
          id: 'sp-3',
          transactionId: 'tx-filter-test',
          category: 'shopping',
          amount: 100000.0,
          note: 'Japanese cookies and snacks',
        ),
      ],
    );

    test('matches by split category in multi-category filter', () {
      final filterFood = TransactionSearchFilter(categories: {'food'});
      expect(filterFood.matches(splitTx), isTrue);

      final filterHealth = TransactionSearchFilter(categories: {'health'});
      expect(filterHealth.matches(splitTx), isTrue);

      final filterTransport = TransactionSearchFilter(categories: {'transport'});
      expect(filterTransport.matches(splitTx), isFalse);
    });

    test('matches by split line note text search', () {
      final queryToothpaste = TransactionSearchFilter(query: 'toothpaste');
      expect(queryToothpaste.matches(splitTx), isTrue);

      final queryCookies = TransactionSearchFilter(query: 'cookies');
      expect(queryCookies.matches(splitTx), isTrue);

      final queryGasoline = TransactionSearchFilter(query: 'gasoline');
      expect(queryGasoline.matches(splitTx), isFalse);
    });
  });

  group('Sync Outbox toBackendOperation Metadata Serialization', () {
    test('serializes splits into metadata JSON for backend sync', () {
      final tx = Transaction(
        id: 'tx-sync-outbox',
        title: 'Supermarket',
        amount: 600000.0,
        type: TransactionType.expense,
        category: 'split',
        date: DateTime(2026, 10, 25),
        splits: [
          const TransactionCategorySplit(
            id: 's1',
            transactionId: 'tx-sync-outbox',
            category: 'food',
            amount: 350000.0,
          ),
          const TransactionCategorySplit(
            id: 's2',
            transactionId: 'tx-sync-outbox',
            category: 'health',
            amount: 150000.0,
          ),
        ],
      );

      final outboxItem = SyncOutboxItem(
        operationId: 'op-sync-1',
        userId: 'u1',
        entityType: 'transaction',
        entityId: tx.id,
        operationType: 'CREATE',
        payload: tx.toMap(),
        version: 1,
      );

      final backendOp = outboxItem.toBackendOperation();
      expect(backendOp['metadata'], isNotNull);
      final meta = jsonDecode(backendOp['metadata'] as String);
      expect(meta['splits'], isNotNull);
      final splitsList = meta['splits'] as List;
      expect(splitsList.length, 2);
      expect(splitsList[0]['category'], 'food');
      expect(splitsList[0]['amount'], 350000.0);
    });
  });

  group('CategorySplitEditor Widget Tests', () {
    testWidgets('renders balance HUD, auto-fills remainder, and balances perfectly', (tester) async {
      List<TransactionCategorySplit> capturedSplits = [];

      final testCategories = [
        Category(id: 'food', icon: Icons.restaurant, color: Colors.orange, label: 'Food & Groceries'),
        Category(id: 'health', icon: Icons.health_and_safety, color: Colors.red, label: 'Health & Toiletries'),
        Category(id: 'shopping', icon: Icons.shopping_bag, color: Colors.pink, label: 'Shopping & Snacks'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CategorySplitEditor(
                totalAmount: 600000.0,
                currencySymbol: 'Rp',
                initialSplits: const [
                  TransactionCategorySplit(
                    id: 'd1',
                    transactionId: '',
                    category: 'food',
                    amount: 350000.0,
                    note: 'Groceries',
                  ),
                  TransactionCategorySplit(
                    id: 'd2',
                    transactionId: '',
                    category: 'health',
                    amount: 150000.0,
                    note: 'Toiletries',
                  ),
                ],
                availableCategories: testCategories,
                onSplitsChanged: (splits) {
                  capturedSplits = splits;
                },
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify Header & HUD
      expect(find.text('Category Split Breakdown'), findsOneWidget);
      expect(find.textContaining('Remaining: Rp 100,000'), findsOneWidget);

      // Tap "+ Add Category Split"
      await tester.tap(find.text('Add Category Split'));
      await tester.pumpAndSettle();

      // Now we have 3 splits, and the remaining 100.000 was auto-assigned to the new split
      expect(find.textContaining('100% Allocated'), findsOneWidget);
      expect(capturedSplits.length, 3);
      final sum = capturedSplits.fold(0.0, (s, item) => s + item.amount);
      expect(sum, 600000.0);
    });
  });
}
