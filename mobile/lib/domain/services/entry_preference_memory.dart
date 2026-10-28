import 'package:peggy/core/utils/tag_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/models/preference_memory.dart';
import 'package:peggy/domain/services/merchant_category_memory.dart';
import 'package:peggy/domain/services/merchant_service.dart';
import 'package:peggy/domain/services/personalization_metrics.dart';
import 'package:sqflite/sqflite.dart' hide Transaction;

enum EntryField { category, pocket, amount, note, tag }

class EntrySuggestion {
  final EntryField field;
  final PreferenceSuggestion evidence;
  const EntrySuggestion(this.field, this.evidence);
  String get value => evidence.valueId;
}

/// Only explicit draft actions produce evidence, after a durable financial save.
class EntryPreferenceMemory {
  final String? userScope;
  final DateTime Function() clock;
  final AppDatabase database;
  EntryPreferenceMemory({
    this.userScope,
    DateTime Function()? clock,
    AppDatabase? database,
  }) : clock = clock ?? DateTime.now,
       database = database ?? AppDatabase();

  String get profile => userScope == null ? 'local' : 'user:$userScope';
  String get ledgerUser => userScope ?? 'guest_user';
  MerchantCategoryMemory get legacy =>
      MerchantCategoryMemory(userScope: userScope);

  static String merchantKey(String title) {
    final normalized = MerchantService().analyzeMerchantText(title);
    return MerchantCategoryMemory.normalizeMerchant(
      normalized.matchedBrand ?? normalized.cleanName,
    );
  }

  Future<void> _initialize() async {
    final db = await database.database;
    final settings = await db.query(
      'local_preference_settings',
      where: 'profile = ?',
      whereArgs: [profile],
    );
    if (settings.isNotEmpty && settings.first['legacy_imported'] == 1) return;
    final old = await legacy.exportLegacyEvidence();
    await db.transaction((txn) async {
      final current = await txn.query(
        'local_preference_settings',
        where: 'profile = ?',
        whereArgs: [profile],
      );
      if (current.isNotEmpty && current.first['legacy_imported'] == 1) return;
      for (final item in old) {
        await txn.insert('local_preference_evidence', {
          'profile': profile,
          'transaction_id': '',
          'merchant': item.merchant,
          'transaction_type': '*',
          'currency': '',
          'field': EntryField.category.name,
          'value': item.value,
          'kind': 'legacy',
          'weight': item.count,
          'decayed_weight': item.decayedWeight,
          'observed_at': item.lastUsed,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      await txn.rawInsert(
        '''
        INSERT INTO local_preference_settings(profile, legacy_imported)
        VALUES (?, 1)
        ON CONFLICT(profile) DO UPDATE SET legacy_imported = 1
      ''',
        [profile],
      );
    });
    // Keep the source as a recovery copy; the import marker prevents reimport.
  }

  Future<bool> isEnabled() async {
    final db = await database.database;
    var rows = await db.query(
      'local_preference_settings',
      where: 'profile = ?',
      whereArgs: [profile],
    );
    if (rows.isNotEmpty && rows.single['enabled'] == 0) return false;
    await _initialize();
    rows = await db.query(
      'local_preference_settings',
      where: 'profile = ?',
      whereArgs: [profile],
    );
    return rows.single['enabled'] == 1;
  }

  Future<void> setEnabled(bool enabled) async {
    // Disabling/reset must also work if legacy JSON is corrupt.
    final db = await database.database;
    await db.rawInsert(
      '''
      INSERT INTO local_preference_settings(profile, enabled)
      VALUES (?, ?)
      ON CONFLICT(profile) DO UPDATE SET enabled = excluded.enabled
    ''',
      [profile, enabled ? 1 : 0],
    );
  }

  Future<List<Map<String, Object?>>> _activeEvidence() async {
    await _initialize();
    final db = await database.database;
    final rows = await db.query(
      'local_preference_evidence',
      where: 'profile = ?',
      whereArgs: [profile],
    );
    final transactions = await db.rawQuery(
      '''
      SELECT * FROM local_transactions WHERE user_id = ? AND id IN (
        SELECT transaction_id FROM local_preference_evidence WHERE profile = ?
      )
    ''',
      [ledgerUser, profile],
    );
    final byId = {
      for (final row in transactions)
        row['id'] as String: Transaction.fromMap(row),
    };
    return rows.where((row) {
      if (row['kind'] == 'legacy') return true;
      final tx = byId[row['transaction_id']];
      if (tx == null ||
          tx.isSplit ||
          (tx.isDeleted && !tx.isVoided) ||
          !{'completed', 'voided'}.contains(tx.status) ||
          merchantKey(tx.title) != row['merchant'] ||
          tx.type.name != row['transaction_type']) {
        return false;
      }
      final field = EntryField.values.byName(row['field'] as String);
      final value = row['value'] as String;
      return switch (field) {
        EntryField.category => tx.category == value,
        EntryField.pocket => tx.pocketId?.toString() == value,
        EntryField.amount =>
          tx.amount.toString() == value && tx.pocketId == row['pocket_id'],
        EntryField.note => tx.description?.trim() == value,
        EntryField.tag => tx.tags.contains(value),
      };
    }).toList();
  }

  Future<List<EntrySuggestion>> suggest({
    required String merchant,
    required TransactionType type,
    required String currency,
    required Set<String> categories,
    required Set<String> pockets,
    required Set<String> tags,
  }) async {
    if (!await isEnabled()) return [];
    final key = merchantKey(merchant);
    if (key.isEmpty) return [];
    final rows = (await _activeEvidence()).where(
      (row) =>
          row['merchant'] == key &&
          (row['transaction_type'] == '*' ||
              row['transaction_type'] == type.name),
    );
    final decay = await legacy.isDecayEnabled();
    final now = clock();
    final results = <EntrySuggestion>[];
    for (final field in EntryField.values) {
      final weights = <String, double>{};
      final rejections = <String, double>{};
      final lastUsed = <String, int>{};
      for (final row in rows.where((r) => r['field'] == field.name)) {
        if ((field == EntryField.amount || field == EntryField.pocket) &&
            row['currency'] != currency) {
          continue;
        }
        final value = row['value'] as String;
        final timestamp = row['observed_at'] as int;
        final raw = (row[decay ? 'decayed_weight' : 'weight'] as num)
            .toDouble();
        final weight = decay
            ? PreferenceScorer.decayedWeight(
                raw,
                DateTime.fromMillisecondsSinceEpoch(timestamp),
                now,
              )
            : raw;
        weights.update(value, (v) => v + weight, ifAbsent: () => weight);
        if (timestamp > (lastUsed[value] ?? 0)) lastUsed[value] = timestamp;
        final rejected = row['rejected_value'] as String?;
        if (rejected != null) {
          rejections.update(
            rejected,
            (v) => v + weight,
            ifAbsent: () => weight,
          );
        }
      }
      for (final value in weights.keys.toList()) {
        weights[value] = weights[value]! / (1 + (rejections[value] ?? 0));
      }
      final eligible = switch (field) {
        EntryField.category => categories,
        EntryField.pocket => pockets,
        EntryField.tag => tags,
        _ => null,
      };
      if (field == EntryField.tag) {
        // Tags are independent, multi-value choices, not competing categories.
        final ranked = weights.keys.toList()
          ..sort((a, b) {
            final byWeight = weights[b]!.compareTo(weights[a]!);
            return byWeight != 0
                ? byWeight
                : lastUsed[b]!.compareTo(lastUsed[a]!);
          });
        for (final value in ranked.where((v) => tags.contains(v)).take(5)) {
          final score = PreferenceScorer.score(
            weights: {value: weights[value]!},
            lastUsed: lastUsed,
          );
          if (score?.isEligible == true) {
            results.add(EntrySuggestion(field, score!));
          }
        }
      } else {
        final score = PreferenceScorer.score(
          weights: weights,
          lastUsed: lastUsed,
          eligibleValues: eligible,
        );
        if (score?.isEligible == true) {
          results.add(EntrySuggestion(field, score!));
        }
      }
    }
    return results;
  }

  Future<void> recordSaved({
    required Transaction savedTransaction,
    required String currency,
    required Set<EntryField> explicitFields,
    Map<EntryField, String> shownSuggestions = const {},
    Map<EntryField, Set<String>> acceptedValues = const {},
  }) async {
    if (explicitFields.isEmpty && acceptedValues.isEmpty) return;
    if (!await isEnabled()) return;
    final transactionId = savedTransaction.id;
    final db = await database.database;
    final diagnosticEvents = <PersonalizationEvent>[];
    await db.transaction((txn) async {
      final settings = await txn.query(
        'local_preference_settings',
        where: 'profile = ?',
        whereArgs: [profile],
      );
      if (settings.single['enabled'] != 1) return;
      final stored = await txn.query(
        'local_transactions',
        where: 'id = ? AND user_id = ?',
        whereArgs: [transactionId, ledgerUser],
      );
      if (stored.isEmpty) {
        throw StateError('Saved transaction is unavailable for learning');
      }
      final tx = Transaction.fromMap(stored.single);
      final splits = await txn.query(
        'local_transaction_splits',
        columns: ['id'],
        where: 'transaction_id = ?',
        whereArgs: [transactionId],
        limit: 1,
      );
      if (splits.isNotEmpty) return;
      if (tx.title != savedTransaction.title ||
          tx.type != savedTransaction.type ||
          tx.category != savedTransaction.category ||
          tx.amount != savedTransaction.amount ||
          tx.pocketId != savedTransaction.pocketId ||
          tx.description != savedTransaction.description) {
        throw StateError(
          'Transaction changed before local learning could complete',
        );
      }
      final merchant = merchantKey(tx.title);
      if (merchant.isEmpty ||
          tx.isSplit ||
          tx.isDeleted ||
          tx.status != 'completed') {
        return;
      }
      for (final field in {...explicitFields, ...acceptedValues.keys}) {
        final values = switch (field) {
          EntryField.category => [tx.category],
          EntryField.pocket => [
            if (tx.pocketId != null) tx.pocketId.toString(),
          ],
          EntryField.amount => [
            if (tx.amount.isFinite && tx.amount > 0) tx.amount.toString(),
          ],
          EntryField.note => [
            if (tx.description?.trim().isNotEmpty == true)
              tx.description!.trim(),
          ],
          EntryField.tag => TagUtils.extract(tx.description),
        };
        // Supersede changed values, but retries retain the original timestamp.
        final existing = await txn.query(
          'local_preference_evidence',
          where: 'profile = ? AND transaction_id = ? AND field = ?',
          whereArgs: [profile, transactionId, field.name],
        );
        for (final row in existing) {
          if (!values.contains(row['value']) ||
              row['merchant'] != merchant ||
              row['transaction_type'] != tx.type.name ||
              row['currency'] != currency ||
              (explicitFields.contains(field) && row['kind'] == 'accepted')) {
            await txn.delete(
              'local_preference_evidence',
              where:
                  'profile = ? AND transaction_id = ? AND field = ? AND value = ?',
              whereArgs: [profile, transactionId, field.name, row['value']],
            );
          }
        }
        for (final value in values) {
          if (!explicitFields.contains(field) &&
              acceptedValues[field]?.contains(value) != true) {
            continue;
          }
          final shown = shownSuggestions[field];
          final explicit = explicitFields.contains(field);
          final weight = explicit ? 1.0 : 0.25;
          await txn.insert(
            'local_preference_evidence',
            {
              'profile': profile,
              'transaction_id': transactionId,
              'merchant': merchant,
              'transaction_type': tx.type.name,
              'currency': currency,
              'pocket_id': tx.pocketId,
              'field': field.name,
              'value': value,
              'kind': explicit ? 'explicit' : 'accepted',
              'rejected_value':
                  field != EntryField.tag &&
                      explicit &&
                      shown != null &&
                      shown != value
                  ? shown
                  : null,
              'weight': weight,
              'decayed_weight': weight,
              'observed_at': clock().millisecondsSinceEpoch,
            },
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
          final inserted =
              Sqflite.firstIntValue(await txn.rawQuery('SELECT changes()')) ==
              1;
          if (inserted) {
            if (acceptedValues[field]?.contains(value) == true) {
              diagnosticEvents.add(PersonalizationEvent.suggestionAccepted);
            }
            if (field != EntryField.tag &&
                explicit &&
                shown != null &&
                shown != value) {
              diagnosticEvents.add(PersonalizationEvent.suggestionRejected);
              diagnosticEvents.add(PersonalizationEvent.suggestionCorrected);
            }
          }
        }
      }
      await txn.rawDelete(
        '''
        DELETE FROM local_preference_evidence WHERE rowid IN (
          SELECT rowid FROM local_preference_evidence
          WHERE profile = ? AND kind != 'legacy'
          ORDER BY observed_at DESC, rowid DESC LIMIT -1 OFFSET 2000
        )
      ''',
        [profile],
      );
    });
    final metrics = PersonalizationMetrics(userScope: userScope, database: db);
    for (final event in diagnosticEvents) {
      await metrics.event(event);
    }
  }

  /// Called inside transaction persistence, including server/conflict updates.
  /// A reversal alone retains classification evidence; splits/deletions do not.
  static Future<void> reconcile(DatabaseExecutor db, Transaction tx) async {
    final profile = tx.userId == 'guest_user' ? 'local' : 'user:${tx.userId}';
    final rows = await db.query(
      'local_preference_evidence',
      where: 'profile = ? AND transaction_id = ?',
      whereArgs: [profile, tx.id],
    );
    for (final row in rows) {
      final value = row['value'];
      if (!EntryField.values.any((field) => field.name == row['field'])) {
        debugPrint(
          'Discarding invalid local preference field during reconciliation',
        );
      }
      final matches =
          !tx.isSplit &&
          (!tx.isDeleted || tx.isVoided) &&
          {'completed', 'voided'}.contains(tx.status) &&
          merchantKey(tx.title) == row['merchant'] &&
          tx.type.name == row['transaction_type'] &&
          switch (row['field']) {
            'category' => tx.category == value,
            'pocket' => tx.pocketId?.toString() == value,
            'amount' =>
              tx.amount.toString() == value && tx.pocketId == row['pocket_id'],
            'note' => tx.description?.trim() == value,
            'tag' => tx.tags.contains(value),
            _ => false,
          };
      if (!matches) {
        await db.delete(
          'local_preference_evidence',
          where:
              'profile = ? AND transaction_id = ? AND field = ? AND value = ?',
          whereArgs: [profile, tx.id, row['field'], value],
        );
      }
    }
  }

  Future<List<String>> inspectMerchants() async {
    final rows = await _activeEvidence();
    final keys = rows.map((row) => row['merchant'] as String).toSet().toList()
      ..sort();
    return keys;
  }

  Future<List<String>> inspectDetails(String merchant) async {
    final rows = (await _activeEvidence()).where(
      (row) => row['merchant'] == merchantKey(merchant),
    );
    final totals = <String, double>{};
    for (final row in rows) {
      final label =
          '${row['field']}: ${row['value']}'
          '${row['kind'] == 'legacy' ? ' (legacy aggregate)' : ''}';
      totals.update(
        label,
        (v) => v + (row['weight'] as num),
        ifAbsent: () => (row['weight'] as num).toDouble(),
      );
    }
    return [
      for (final entry in totals.entries)
        '${entry.key} · ${entry.value.toStringAsFixed(2)} evidence',
    ];
  }

  Future<void> forget(String merchant) async {
    await _initialize();
    final db = await database.database;
    await db.delete(
      'local_preference_evidence',
      where: 'profile = ? AND merchant = ?',
      whereArgs: [profile, merchantKey(merchant)],
    );
    await legacy.forget(merchant);
  }

  Future<void> reset() async {
    final db = await database.database;
    await db.transaction((txn) async {
      await txn.delete(
        'local_preference_evidence',
        where: 'profile = ?',
        whereArgs: [profile],
      );
      await txn.delete(
        'local_personalization_state',
        where: 'profile = ? AND key = ?',
        whereArgs: [profile, 'workflow_v1'],
      );
      await txn.rawInsert(
        '''
        INSERT INTO local_preference_settings(profile, legacy_imported)
        VALUES (?, 1)
        ON CONFLICT(profile) DO UPDATE SET legacy_imported = 1
      ''',
        [profile],
      );
    });
    await legacy.reset();
  }
}
