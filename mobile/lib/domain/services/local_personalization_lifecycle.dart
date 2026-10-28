import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

/// Local erasure only: never deletes a server account or financial records.
class LocalPersonalizationLifecycle {
  LocalPersonalizationLifecycle({
    this.userScope,
    Database? database,
    SharedPreferences? preferences,
  }) : _database = database,
       _preferences = preferences;

  final String? userScope;
  final Database? _database;
  final SharedPreferences? _preferences;
  String get profile => userScope == null ? 'local' : 'user:$userScope';
  Future<Database> get _db async => _database ?? await AppDatabase().database;

  Future<bool> forgetOnSignOut() async {
    final db = await _db;
    final rows = await db.query(
      'local_personalization_state',
      where: 'profile = ? AND key = ?',
      whereArgs: [profile, 'privacy_forget_on_signout'],
    );
    return rows.isNotEmpty && rows.first['value'] == 'true';
  }

  Future<void> setForgetOnSignOut(bool enabled) async {
    final db = await _db;
    await db.insert('local_personalization_state', {
      'profile': profile,
      'key': 'privacy_forget_on_signout',
      'value': enabled.toString(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> beforeSignOut() async {
    if (await forgetOnSignOut()) await purge();
  }

  Future<void> purge() async {
    final db = await _db;
    // Fail closed during cross-store deletion; SQLite and preferences cannot
    // participate in a shared transaction. A failed operation is safe to retry.
    await db.rawInsert(
      '''
      INSERT INTO local_preference_settings(profile, enabled, legacy_imported)
      VALUES (?, 0, 1)
      ON CONFLICT(profile) DO UPDATE SET enabled = 0, legacy_imported = 1
    ''',
      [profile],
    );
    final prefs = _preferences ?? await SharedPreferences.getInstance();
    final suffix = userScope?.trim().isNotEmpty == true ? userScope! : 'local';
    for (final key in [
      'merchant_category_memory_v1_$suffix',
      'merchant_category_memory_v1_${suffix}_decay',
    ]) {
      if (prefs.containsKey(key) && !await prefs.remove(key)) {
        throw StateError('Could not erase local personalization preferences');
      }
    }
    await db.transaction((txn) async {
      for (final table in [
        'local_preference_evidence',
        'local_preference_settings',
        'local_personalization_state',
      ]) {
        await txn.delete(table, where: 'profile = ?', whereArgs: [profile]);
      }
      // Retain only a no-content opt-out marker, preventing legacy reimport.
      await txn.insert('local_preference_settings', {
        'profile': profile,
        'enabled': 0,
        'legacy_imported': 1,
      });
    });
  }

  Future<Map<String, int>> storageCounts() async {
    final db = await _db;
    final counts = <String, int>{};
    for (final table in [
      'local_preference_evidence',
      'local_preference_settings',
      'local_personalization_state',
    ]) {
      counts[table] =
          Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM $table WHERE profile = ?', [
              profile,
            ]),
          ) ??
          0;
    }
    final prefs = _preferences ?? await SharedPreferences.getInstance();
    final suffix = userScope?.trim().isNotEmpty == true ? userScope! : 'local';
    counts['legacy_keys'] = [
      'merchant_category_memory_v1_$suffix',
      'merchant_category_memory_v1_${suffix}_decay',
    ].where(prefs.containsKey).length;
    counts['state_payload_bytes'] =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COALESCE(SUM(length(CAST(value AS BLOB))), 0) '
            'FROM local_personalization_state WHERE profile = ?',
            [profile],
          ),
        ) ??
        0;
    counts['evidence_text_bytes'] =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COALESCE(SUM(length(CAST(merchant AS BLOB)) + '
            'length(CAST(value AS BLOB)) + '
            'length(CAST(COALESCE(rejected_value, \'\') AS BLOB))), 0) '
            'FROM local_preference_evidence WHERE profile = ?',
            [profile],
          ),
        ) ??
        0;
    return counts;
  }
}
