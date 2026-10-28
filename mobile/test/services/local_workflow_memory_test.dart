import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/entry_preference_memory.dart';
import 'package:peggy/domain/services/local_workflow_memory.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalWorkflowMemory memory;
  final now = DateTime(2026, 10, 28);
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppDatabase().initInMemory();
    memory = LocalWorkflowMemory(clock: () => now);
  });
  tearDown(() => AppDatabase().close());

  test(
    'explicit aliases resolve exact queries without rewriting ledger identity',
    () async {
      await memory.setAlias('Weekly Laundry', 'Local Laundry');
      expect(await memory.resolveQuery('weekly laundry'), 'Local Laundry');
      expect(
        await memory.resolveQuery('weekly laundry extra'),
        'weekly laundry extra',
      );
      expect(await memory.aliases(), {'weekly laundry': 'Local Laundry'});
      final db = await AppDatabase().database;
      expect(await db.query('local_transactions'), isEmpty);
      expect(await db.query('sync_outbox'), isEmpty);
      await memory.forgetAlias('Weekly Laundry');
      expect(await memory.aliases(), isEmpty);
    },
  );

  test(
    'profile isolation includes aliases, searches and choice evidence',
    () async {
      final other = LocalWorkflowMemory(userScope: 'other');
      await memory.setAlias('Laundry', 'Local Laundry');
      await memory.recordSearch('Laundry');
      await memory.recordChoice(
        context: 'budget_category',
        value: 'food',
        eventId: 'one',
      );
      expect(await other.aliases(), isEmpty);
      expect(await other.recentSearches(), isEmpty);
      expect(await other.choiceWeights('budget_category'), isEmpty);
    },
  );

  test(
    'search history records submissions only and stays bounded and forgettable',
    () async {
      for (var i = 0; i < 25; i++) {
        await memory.recordSearch('Search $i');
      }
      expect(await memory.recentSearches(), hasLength(20));
      expect(await memory.recentSearches(), isNot(contains('Search 0')));
      await memory.forgetSearches();
      expect(await memory.recentSearches(), isEmpty);
    },
  );

  test(
    'retry identities preserve one observation and need three explicit choices',
    () async {
      await memory.recordChoice(
        context: 'allocation_target',
        value: 'goal',
        eventId: '1',
      );
      await memory.recordChoice(
        context: 'allocation_target',
        value: 'goal',
        eventId: '1',
      );
      expect(await memory.choiceWeights('allocation_target'), {'goal': 1.0});
      expect(
        await memory.rankedChoices('allocation_target', {'goal'}),
        isEmpty,
      );
      for (final event in ['2', '3']) {
        await memory.recordChoice(
          context: 'allocation_target',
          value: 'goal',
          eventId: event,
        );
      }
      expect(await memory.rankedChoices('allocation_target', {'goal'}), [
        'goal',
      ]);
      expect(
        await memory.rankedChoices('allocation_target', {'deleted-goal'}),
        isEmpty,
      );
      expect(
        await memory.rankedChoices('goal_source:other', {'goal'}),
        isEmpty,
      );
    },
  );

  test(
    'disable suppresses all workflow recall and feedback, reenable retains history',
    () async {
      await memory.setAlias('Laundry', 'Local Laundry');
      await memory.recordSearch('Laundry');
      await memory.entry.setEnabled(false);
      expect(await memory.aliases(), isEmpty);
      expect(await memory.resolveQuery('Laundry'), 'Laundry');
      expect(await memory.recentSearches(), isEmpty);
      await memory.recordSearch('Unreviewed');
      await memory.recordChoice(
        context: 'budget_category',
        value: 'food',
        eventId: 'one',
      );
      await expectLater(memory.setAlias('New', 'Merchant'), throwsStateError);
      await memory.entry.setEnabled(true);
      expect(await memory.recentSearches(), ['Laundry']);
      expect(await memory.choiceWeights('budget_category'), isEmpty);
      expect(await memory.aliases(), isNotEmpty);
    },
  );

  test(
    'entry-memory reset also clears aliases/searches/workflow choices only for profile',
    () async {
      final other = LocalWorkflowMemory(userScope: 'other');
      await memory.setAlias('Laundry', 'Local Laundry');
      await other.setAlias('Grocer', 'Local Grocer');
      await EntryPreferenceMemory().reset();
      expect(await memory.aliases(), isEmpty);
      expect(await other.aliases(), isNotEmpty);
    },
  );

  test('malformed memory surfaces an error and reset recovers', () async {
    final db = await AppDatabase().database;
    await db.insert('local_personalization_state', {
      'profile': 'local',
      'key': 'workflow_v1',
      'value': jsonEncode({'aliases': []}),
    });
    await expectLater(memory.aliases(), throwsFormatException);
    await memory.reset();
    expect(await memory.aliases(), isEmpty);
  });

  test(
    'analysis reads durable profile records and known matching currencies only',
    () async {
      final db = await AppDatabase().database;
      await db.insert(
        'local_pockets',
        const Pocket(
          id: '1',
          name: 'Cash',
          type: PocketType.cash,
          balance: 1000,
          currency: 'USD',
        ).toMap(userId: 'guest_user'),
      );
      for (final (id, user, pocket) in [
        ('own', 'guest_user', 1),
        ('foreign', 'other', 1),
        ('unknown', 'guest_user', 2),
      ]) {
        await db.insert(
          'local_transactions',
          Transaction(
            id: id,
            userId: user,
            title: 'Laundry',
            amount: 10,
            type: TransactionType.expense,
            category: 'household',
            date: now,
            pocketId: pocket,
          ).toMap(),
        );
      }
      final rows = await memory.observations();
      expect(rows, hasLength(1));
      expect(rows.single.transaction.id, 'own');
      expect(rows.single.currency, 'USD');
      expect(await db.query('sync_outbox'), isEmpty);
    },
  );

  test(
    'schema22 migration contract and empty state do not mutate balances',
    () async {
      final db = await AppDatabase().database;
      expect(await db.getVersion(), 22);
      expect(await memory.observations(), isEmpty);
      expect(await memory.choiceWeights('budget_category'), isEmpty);
      expect(await db.query('local_pockets'), isEmpty);
    },
  );

  test(
    'version21 upgrade preserves evidence while adding workflow state',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'peggy_workflow_upgrade_',
      );
      try {
        await AppDatabase().close();
        final old = await databaseFactoryFfi.openDatabase(
          p.join(directory.path, 'peggy_local.db'),
          options: OpenDatabaseOptions(
            version: 21,
            onCreate: (db, _) async {
              await db.execute(
                'CREATE TABLE local_preference_settings '
                '(profile TEXT PRIMARY KEY, enabled INTEGER, legacy_imported INTEGER)',
              );
              await db.insert('local_preference_settings', {
                'profile': 'local',
                'enabled': 0,
                'legacy_imported': 1,
              });
              await db.execute(
                'CREATE TABLE local_pockets '
                '(id TEXT PRIMARY KEY, balance REAL)',
              );
              await db.insert('local_pockets', {'id': '1', 'balance': 321.0});
              await db.execute(
                'CREATE TABLE local_preference_evidence '
                '(profile TEXT, transaction_id TEXT, value TEXT)',
              );
              await db.insert('local_preference_evidence', {
                'profile': 'local',
                'transaction_id': 'tx',
                'value': 'food',
              });
            },
          ),
        );
        await old.close();
        await AppDatabase().initAtDirectory(directory.path);
        final upgraded = await AppDatabase().database;
        expect(await upgraded.getVersion(), 22);
        expect((await upgraded.query('local_preference_settings')).single, {
          'profile': 'local',
          'enabled': 0,
          'legacy_imported': 1,
        });
        expect(await upgraded.query('local_personalization_state'), isEmpty);
        expect((await upgraded.query('local_pockets')).single, {
          'id': '1',
          'balance': 321.0,
          'is_shared': 0,
          'member_count': 1,
        });
        expect((await upgraded.query('local_preference_evidence')).single, {
          'profile': 'local',
          'transaction_id': 'tx',
          'value': 'food',
        });
      } finally {
        await AppDatabase().close();
        await directory.delete(recursive: true);
      }
    },
  );
}
