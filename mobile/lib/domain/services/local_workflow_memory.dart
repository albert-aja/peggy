import 'dart:convert';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/models/preference_memory.dart';
import 'package:peggy/domain/services/entry_preference_memory.dart';
import 'package:peggy/domain/services/local_pattern_analyzer.dart';
import 'package:sqflite/sqflite.dart' hide Transaction;

class LocalWorkflowMemory {
  final String? userScope;
  final AppDatabase database;
  final DateTime Function() clock;
  LocalWorkflowMemory({
    this.userScope,
    AppDatabase? database,
    DateTime Function()? clock,
  }) : database = database ?? AppDatabase(),
       clock = clock ?? DateTime.now;

  String get profile => userScope == null ? 'local' : 'user:$userScope';
  EntryPreferenceMemory get entry =>
      EntryPreferenceMemory(userScope: userScope, database: database);
  static const _stateKey = 'workflow_v1';

  Future<Map<String, dynamic>> _read(DatabaseExecutor db) async {
    final rows = await db.query(
      'local_personalization_state',
      where: 'profile = ? AND key = ?',
      whereArgs: [profile, _stateKey],
    );
    if (rows.isEmpty) return {};
    final decoded = jsonDecode(rows.single['value'] as String);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid local workflow memory');
    }
    return decoded;
  }

  Map<String, dynamic> _map(Map<String, dynamic> state, String key) {
    final value = state[key];
    if (value == null) return {};
    if (value is! Map<String, dynamic>) {
      throw FormatException('Invalid workflow section: $key');
    }
    return value;
  }

  Future<void> _write(DatabaseExecutor db, Map<String, dynamic> state) => db
      .insert(
        'local_personalization_state',
        {'profile': profile, 'key': _stateKey, 'value': jsonEncode(state)},
        conflictAlgorithm: ConflictAlgorithm.replace,
      )
      .then((_) {});

  Future<bool> get enabled => entry.isEnabled();

  Future<bool> _enabledIn(DatabaseExecutor db) async {
    final rows = await db.query(
      'local_preference_settings',
      where: 'profile = ?',
      whereArgs: [profile],
    );
    return rows.isNotEmpty && rows.single['enabled'] == 1;
  }

  Future<Map<String, String>> aliases() async {
    if (!await enabled) return {};
    final state = await _read(await database.database);
    return _map(state, 'aliases').map((key, value) {
      if (value is! String || key.isEmpty || value.trim().isEmpty) {
        throw const FormatException('Invalid local alias');
      }
      return MapEntry(key, value);
    });
  }

  Future<void> setAlias(String alias, String canonicalTitle) async {
    final key = EntryPreferenceMemory.merchantKey(alias);
    final target = canonicalTitle.trim();
    if (key.isEmpty ||
        key.length > 80 ||
        target.isEmpty ||
        target.length > 200) {
      throw ArgumentError('Alias and merchant must be nonempty and bounded');
    }
    if (!await enabled) throw StateError('Local personalization is disabled');
    final db = await database.database;
    await db.transaction((txn) async {
      if (!await _enabledIn(txn)) {
        throw StateError('Local personalization is disabled');
      }
      final state = await _read(txn);
      final current = _map(state, 'aliases');
      if (!current.containsKey(key) && current.length >= 100) {
        throw StateError('Forget an alias before adding more than 100');
      }
      current[key] = target;
      state['aliases'] = current;
      await _write(txn, state);
    });
  }

  Future<void> forgetAlias(String alias) async {
    final db = await database.database;
    await db.transaction((txn) async {
      final state = await _read(txn);
      final current = _map(state, 'aliases');
      current.remove(EntryPreferenceMemory.merchantKey(alias));
      state['aliases'] = current;
      await _write(txn, state);
    });
  }

  Future<String> resolveQuery(String query) async {
    final stored = await aliases();
    return stored[EntryPreferenceMemory.merchantKey(query)] ?? query;
  }

  Future<void> recordSearch(String query) async {
    final value = query.trim();
    if (value.isEmpty || value.length > 120) {
      throw ArgumentError('Search must contain 1-120 characters');
    }
    if (!await enabled) return;
    final db = await database.database;
    await db.transaction((txn) async {
      if (!await _enabledIn(txn)) return;
      final state = await _read(txn);
      final recent = _map(state, 'searches');
      recent.remove(value);
      recent[value] = clock().millisecondsSinceEpoch;
      while (recent.length > 20) {
        recent.remove(recent.keys.first);
      }
      state['searches'] = recent;
      await _write(txn, state);
    });
  }

  Future<List<String>> recentSearches() async {
    if (!await enabled) return [];
    final state = await _read(await database.database);
    final searches = _map(state, 'searches');
    if (searches.values.any((value) => value is! int)) {
      throw const FormatException('Invalid local search timestamp');
    }
    final keys = searches.keys.toList()
      ..sort((a, b) => (searches[b] as int).compareTo(searches[a] as int));
    return keys;
  }

  Future<void> forgetSearches() async {
    final db = await database.database;
    await db.transaction((txn) async {
      final state = await _read(txn);
      state.remove('searches');
      await _write(txn, state);
    });
  }

  /// Call only after a successful durable, explicit budget/allocation action.
  Future<void> recordChoice({
    required String context,
    required String value,
    required String eventId,
  }) async {
    if (context.isEmpty || value.isEmpty || eventId.isEmpty) {
      throw ArgumentError('Choice context, value and event identity required');
    }
    if (!await enabled) return;
    final db = await database.database;
    await db.transaction((txn) async {
      if (!await _enabledIn(txn)) return;
      final state = await _read(txn);
      final events = _map(state, 'choices');
      if (events.containsKey(eventId)) return;
      events[eventId] = {
        'context': context,
        'value': value,
        'time': clock().millisecondsSinceEpoch,
      };
      while (events.length > 1000) {
        events.remove(events.keys.first);
      }
      state['choices'] = events;
      await _write(txn, state);
    });
  }

  Future<Map<String, double>> choiceWeights(String context) async {
    if (!await enabled) return {};
    final state = await _read(await database.database);
    final events = _map(state, 'choices');
    final weights = <String, double>{};
    final decay = await entry.legacy.isDecayEnabled();
    for (final item in events.values) {
      if (item is! Map<String, dynamic> ||
          item['context'] is! String ||
          item['value'] is! String ||
          item['time'] is! int) {
        throw const FormatException('Invalid local choice evidence');
      }
      if (item['context'] != context) continue;
      final value = item['value'] as String;
      final weight = decay
          ? PreferenceScorer.decayedWeight(
              1,
              DateTime.fromMillisecondsSinceEpoch(item['time'] as int),
              clock(),
            )
          : 1.0;
      weights.update(value, (old) => old + weight, ifAbsent: () => weight);
    }
    return weights;
  }

  Future<List<String>> rankedChoices(
    String context,
    Set<String> available,
  ) async {
    final weights = await choiceWeights(context);
    final keys =
        weights.keys
            .where((key) => available.contains(key) && weights[key]! >= 3)
            .toList()
          ..sort((a, b) {
            final score = weights[b]!.compareTo(weights[a]!);
            return score != 0 ? score : a.compareTo(b);
          });
    return keys.take(5).toList();
  }

  Future<List<PatternObservation>> observations() async {
    if (!await enabled) return [];
    final db = await database.database;
    final rows = await db.rawQuery(
      '''
      SELECT t.*, p.currency AS pattern_currency, p.is_shared AS pattern_shared
      FROM local_transactions t
      JOIN local_pockets p ON p.id = CAST(t.pocket_id AS TEXT)
        AND p.user_id = t.user_id AND p.is_deleted = 0
      WHERE t.user_id = ? AND t.is_deleted = 0 AND t.status = 'completed'
        AND NOT EXISTS (
          SELECT 1 FROM local_transaction_splits s WHERE s.transaction_id = t.id
        )
      ORDER BY t.date DESC LIMIT 2000
    ''',
      [userScope ?? 'guest_user'],
    );
    return [
      for (final row in rows)
        if (row['pattern_currency'] is String)
          PatternObservation(
            Transaction.fromMap(row),
            row['pattern_currency'] as String,
            isShared: row['pattern_shared'] == 1,
          ),
    ];
  }

  Future<void> reset() async {
    final db = await database.database;
    await db.delete(
      'local_personalization_state',
      where: 'profile = ? AND key = ?',
      whereArgs: [profile, _stateKey],
    );
  }
}
