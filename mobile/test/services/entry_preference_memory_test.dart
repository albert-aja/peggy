import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;

import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_transaction_repository.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/transaction_category_split.dart';
import 'package:peggy/domain/services/entry_preference_memory.dart';
import 'package:peggy/domain/services/merchant_category_memory.dart';
import 'package:peggy/domain/services/personalization_metrics.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  var now = DateTime.utc(2026, 1, 1);
  late EntryPreferenceMemory memory;
  final repository = LocalTransactionRepository();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() async {
    await AppDatabase().initInMemory();
    SharedPreferences.setMockInitialValues({});
    now = DateTime.utc(2026, 1, 1);
    memory = EntryPreferenceMemory(clock: () => now);
  });
  tearDown(() => AppDatabase().close());

  Transaction transaction(
    String id, {
    String merchant = 'Indomaret',
    String category = 'shopping',
    double amount = 25000,
    String note = 'Household refill #home',
    String user = 'guest_user',
    TransactionType type = TransactionType.expense,
  }) => Transaction(
    id: id,
    title: merchant,
    category: category,
    amount: amount,
    description: note,
    userId: user,
    type: type,
    pocketId: 2,
    date: now,
  );

  Future<void> save(
    Transaction tx, {
    EntryPreferenceMemory? target,
    Set<EntryField> fields = const {
      EntryField.category,
      EntryField.pocket,
      EntryField.amount,
      EntryField.note,
      EntryField.tag,
    },
    Map<EntryField, String> shown = const {},
    Set<EntryField> accepted = const {},
    String currency = 'IDR',
  }) async {
    await repository.saveServerTransactions([tx]);
    await (target ?? memory).recordSaved(
      savedTransaction: tx,
      currency: currency,
      explicitFields: fields,
      shownSuggestions: shown,
      acceptedValues: {
        for (final field in accepted)
          field: switch (field) {
            EntryField.category => {tx.category},
            EntryField.pocket => {tx.pocketId.toString()},
            EntryField.amount => {tx.amount.toString()},
            EntryField.note => {tx.description!.trim()},
            EntryField.tag => tx.tags.toSet(),
          },
      },
    );
  }

  Future<List<EntrySuggestion>> suggest({
    EntryPreferenceMemory? target,
    String currency = 'IDR',
    Set<String> pockets = const {'2'},
    Set<String> tags = const {'home'},
    TransactionType type = TransactionType.expense,
  }) => (target ?? memory).suggest(
    merchant: 'Indomaret',
    type: type,
    currency: currency,
    categories: {'food', 'shopping'},
    pockets: pockets,
    tags: tags,
  );

  test('schema version 22 includes local-only evidence and settings', () async {
    final db = await AppDatabase().database;
    expect(await db.getVersion(), 22);
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE name LIKE 'local_preference_%'",
    );
    expect(tables, hasLength(2));
  });

  test(
    'diagnostics count durable accept/correction once across retries',
    () async {
      final metrics = PersonalizationMetrics();
      await metrics.setEnabled(true);
      final tx = transaction('feedback');
      await save(
        tx,
        fields: {EntryField.category},
        shown: {EntryField.category: 'food'},
      );
      await save(
        tx,
        fields: {EntryField.category},
        shown: {EntryField.category: 'food'},
      );
      var data = await metrics.inspect();
      expect(data['suggestionRejected'], 1);
      expect(data['suggestionCorrected'], 1);
      final accepted = transaction('accepted');
      await save(accepted, fields: {}, accepted: {EntryField.amount});
      await save(accepted, fields: {}, accepted: {EntryField.amount});
      data = await metrics.inspect();
      expect(data['suggestionAccepted'], 1);
      expect(
        data.keys,
        unorderedEquals([
          'suggestionRejected',
          'suggestionCorrected',
          'suggestionAccepted',
        ]),
      );
    },
  );

  test(
    'version 20 upgrade adds memory tables without altering financial rows',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'peggy_preference_upgrade_',
      );
      try {
        await AppDatabase().close();
        final old = await databaseFactoryFfi.openDatabase(
          p.join(directory.path, 'peggy_local.db'),
          options: OpenDatabaseOptions(
            version: 20,
            onCreate: (db, version) async {
              await db.execute(
                'CREATE TABLE local_transactions (id TEXT PRIMARY KEY, amount REAL)',
              );
              await db.insert('local_transactions', {
                'id': 'preserve',
                'amount': 12345,
              });
            },
          ),
        );
        await old.close();
        await AppDatabase().initAtDirectory(directory.path);
        final upgraded = await AppDatabase().database;
        expect(await upgraded.getVersion(), 22);
        expect(await upgraded.query('local_transactions'), [
          {'id': 'preserve', 'amount': 12345.0},
        ]);
        expect(await upgraded.query('local_preference_evidence'), isEmpty);
        expect(await upgraded.query('local_preference_settings'), isEmpty);
      } finally {
        await AppDatabase().close();
        await directory.delete(recursive: true);
      }
    },
  );

  test('three explicit saved observations suggest all Tier 1 fields', () async {
    for (var i = 0; i < 3; i++) {
      await save(transaction('$i'));
    }
    final results = await suggest();
    expect(results.map((s) => s.field).toSet(), EntryField.values.toSet());
    expect(
      results.firstWhere((s) => s.field == EntryField.amount).value,
      '25000.0',
    );
    expect(
      results.firstWhere((s) => s.field == EntryField.note).value,
      'Household refill #home',
    );
    expect(
      (await suggest(currency: 'USD')).map((s) => s.field),
      isNot(contains(EntryField.amount)),
    );
    expect(
      (await suggest(pockets: {})).map((s) => s.field),
      isNot(contains(EntryField.pocket)),
    );
    expect(
      (await suggest(tags: {})).map((s) => s.field),
      isNot(contains(EntryField.tag)),
    );
    expect(await suggest(type: TransactionType.income), isEmpty);
    final db = await AppDatabase().database;
    expect(
      await db.query('sync_outbox'),
      isEmpty,
      reason: 'Learning never adds sync operations',
    );
  });

  test('retries are idempotent and do not refresh recency', () async {
    final tx = transaction('same');
    await save(tx);
    now = now.add(const Duration(days: 10));
    await save(tx);
    final db = await AppDatabase().database;
    final rows = await db.query('local_preference_evidence');
    expect(rows, hasLength(5));
    expect(rows.map((row) => row['observed_at']).toSet(), {
      DateTime.utc(2026, 1, 1).millisecondsSinceEpoch,
    });
    expect(await suggest(), isEmpty);
  });

  test(
    'stale post-save callbacks cannot learn a newer transaction snapshot',
    () async {
      final original = transaction('edited');
      await repository.saveServerTransactions([
        transaction('edited', amount: 90000),
      ]);
      await expectLater(
        memory.recordSaved(
          savedTransaction: original,
          currency: 'IDR',
          explicitFields: {EntryField.amount},
        ),
        throwsStateError,
      );
      expect(await memory.inspectMerchants(), isEmpty);
    },
  );

  test(
    'split conversion removes evidence and never trains split fields',
    () async {
      final tx = transaction('split');
      await save(tx);
      final split = tx.copyWith(
        category: 'split',
        splits: [
          TransactionCategorySplit(
            id: 's1',
            transactionId: 'split',
            category: 'food',
            amount: 25000,
          ),
        ],
      );
      await save(split);
      expect(await memory.inspectMerchants(), isEmpty);
    },
  );
  test('unreviewed defaults never train; accepted chips count less', () async {
    for (var i = 0; i < 4; i++) {
      await save(transaction('$i'), fields: {}, accepted: {EntryField.note});
    }
    expect(await suggest(), isEmpty);
    final rows = await (await AppDatabase().database).query(
      'local_preference_evidence',
    );
    expect(rows.every((row) => row['kind'] == 'accepted'), isTrue);
    expect(rows.every((row) => row['weight'] == 0.25), isTrue);
  });

  test('accepting one tag never trains other untouched tags', () async {
    final tx = transaction('tags', note: 'Imported note #old #chosen');
    await repository.saveServerTransactions([tx]);
    await memory.recordSaved(
      savedTransaction: tx,
      currency: 'IDR',
      explicitFields: {},
      acceptedValues: {
        EntryField.tag: {'chosen'},
      },
    );
    final rows = await (await AppDatabase().database).query(
      'local_preference_evidence',
    );
    expect(rows, hasLength(1));
    expect(rows.single['value'], 'chosen');
    expect(rows.single['weight'], 0.25);
  });

  test('rejection only recorded when a real suggestion was shown', () async {
    await save(transaction('correction'), shown: {EntryField.category: 'food'});
    await save(transaction('manual'));
    final rows = await (await AppDatabase().database).query(
      'local_preference_evidence',
      where: 'field = ?',
      whereArgs: ['category'],
    );
    expect(
      rows.singleWhere(
        (r) => r['transaction_id'] == 'correction',
      )['rejected_value'],
      'food',
    );
    expect(
      rows.singleWhere(
        (r) => r['transaction_id'] == 'manual',
      )['rejected_value'],
      isNull,
    );
  });

  test('edits supersede evidence without independent observations', () async {
    for (var i = 0; i < 3; i++) {
      await save(transaction('$i'));
    }
    await save(
      transaction('0', category: 'food'),
      fields: {EntryField.category},
    );
    final rows = await (await AppDatabase().database).query(
      'local_preference_evidence',
      where: 'field = ?',
      whereArgs: ['category'],
    );
    expect(rows, hasLength(3));
    expect(
      (await suggest()).map((s) => s.field),
      isNot(contains(EntryField.category)),
    );
    await repository.saveServerTransactions([
      transaction('1', merchant: 'Other shop'),
    ]);
    expect(
      (await memory.inspectDetails('Indomaret')).join(),
      isNot(contains('4.00')),
    );
    // Reverting synced data must not resurrect the superseded contribution.
    await repository.saveServerTransactions([transaction('1')]);
    final retained = await (await AppDatabase().database).query(
      'local_preference_evidence',
      where: 'transaction_id = ?',
      whereArgs: ['1'],
    );
    expect(retained, isEmpty);
  });

  test(
    'void retains classification, deletion and split exclude evidence',
    () async {
      for (var i = 0; i < 3; i++) {
        await save(transaction('$i'));
      }
      await repository.saveServerTransactions([
        transaction('0').copyWith(status: 'voided', isDeleted: true),
      ]);
      expect(await suggest(), hasLength(5));
      await repository.saveServerTransactions([
        transaction('0').copyWith(status: 'deleted', isDeleted: true),
      ]);
      expect(await suggest(), isEmpty);
    },
  );

  test(
    'disabled learning stops writes/recall, reset preserves settings',
    () async {
      for (var i = 0; i < 3; i++) {
        await save(transaction('$i'));
      }
      await memory.setEnabled(false);
      await save(transaction('ignored'));
      expect(await suggest(), isEmpty);
      expect(await memory.inspectMerchants(), ['indomaret']);
      await memory.reset();
      expect(await memory.isEnabled(), isFalse);
      expect(await memory.inspectMerchants(), isEmpty);
      expect(
        await (await AppDatabase().database).query('local_transactions'),
        hasLength(4),
      );
    },
  );

  test(
    'profiles isolate events, controls, forget and anonymous memory',
    () async {
      final a = EntryPreferenceMemory(userScope: 'a');
      final b = EntryPreferenceMemory(userScope: 'b');
      for (var i = 0; i < 3; i++) {
        await save(transaction('a$i', user: 'a'), target: a);
      }
      expect(await suggest(target: a), hasLength(5));
      expect(await suggest(target: b), isEmpty);
      expect(await suggest(), isEmpty);
      await b.setEnabled(false);
      expect(await a.isEnabled(), isTrue);
      await a.forget('INDOMARET!');
      expect(await suggest(target: a), isEmpty);
    },
  );

  test(
    'legacy import preserves aggregate provenance and decay exactly once',
    () async {
      final old = MerchantCategoryMemory(clock: () => now);
      for (var i = 0; i < 6; i++) {
        await old.recordOverride(merchant: 'Indomaret', categoryId: 'shopping');
      }
      expect(await suggest(), hasLength(1));
      expect(
        (await memory.inspectDetails('Indomaret')).single,
        contains('legacy aggregate'),
      );
      await old.setDecayEnabled(true);
      now = now.add(const Duration(days: 90));
      expect(
        (await suggest()).single.evidence.effectiveEvidence,
        closeTo(3, 0.001),
      );
      final db = await AppDatabase().database;
      expect(await db.query('local_preference_evidence'), hasLength(1));
      await memory.forget('Indomaret');
      expect(await suggest(), isEmpty);
      expect(await EntryPreferenceMemory().inspectMerchants(), isEmpty);
    },
  );

  test(
    'malformed legacy can be disabled or reset without financial loss',
    () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'merchant_category_memory_v1_local',
        jsonEncode({'bad': 1}),
      );
      await expectLater(suggest(), throwsFormatException);
      await memory.setEnabled(false);
      expect(await suggest(), isEmpty);
      await memory.reset();
      await memory.setEnabled(true);
      expect(await suggest(), isEmpty);
    },
  );

  test(
    'retention is bounded per profile without touching ledger records',
    () async {
      await memory.isEnabled();
      final db = await AppDatabase().database;
      final batch = db.batch();
      for (var i = 0; i < 2001; i++) {
        batch.insert('local_preference_evidence', {
          'profile': 'local',
          'transaction_id': 'old-$i',
          'merchant': 'indomaret',
          'transaction_type': 'expense',
          'currency': 'IDR',
          'field': 'category',
          'value': 'shopping',
          'kind': 'explicit',
          'weight': 1,
          'decayed_weight': 1,
          'observed_at': i + 1,
        });
      }
      await batch.commit(noResult: true);
      await save(transaction('new'), fields: {EntryField.category});
      expect(await db.query('local_preference_evidence'), hasLength(2000));
      expect(await db.query('local_transactions'), hasLength(1));
    },
  );

  test(
    'malformed field evidence cannot block financial reconciliation',
    () async {
      await save(transaction('corrupt'));
      final db = await AppDatabase().database;
      await db.update(
        'local_preference_evidence',
        {'field': 'invalid-field'},
        where: 'field = ?',
        whereArgs: ['category'],
      );
      await repository.saveServerTransactions([
        transaction('corrupt', amount: 30000),
      ]);
      expect(
        await db.query(
          'local_preference_evidence',
          where: 'field = ?',
          whereArgs: ['invalid-field'],
        ),
        isEmpty,
      );
      expect(
        (await repository.getById('corrupt', 'guest_user'))!.amount,
        30000,
      );
    },
  );

  test(
    'varying amounts and distinct note wording do not become universal',
    () async {
      for (var i = 0; i < 4; i++) {
        await save(
          transaction(
            '$i',
            amount: 10000 + i * 1000,
            note: 'Trip ${i + 1} #home',
          ),
        );
      }
      final results = await suggest();
      expect(results.map((s) => s.field), isNot(contains(EntryField.amount)));
      expect(results.map((s) => s.field), isNot(contains(EntryField.note)));
      expect(results.map((s) => s.field), contains(EntryField.tag));
    },
  );
}
