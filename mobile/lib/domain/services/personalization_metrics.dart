import 'dart:convert';
import 'package:flutter/foundation.dart';

import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:sqflite/sqflite.dart';

enum PersonalizationEvent {
  suggestionShown,
  suggestionAccepted,
  suggestionRejected,
  suggestionCorrected,
  entryStarted,
  entryCompleted,
}

/// Content-free, device-only diagnostics. There is deliberately no upload API.
class PersonalizationMetrics {
  PersonalizationMetrics({this.userScope, Database? database})
    : _database = database;

  final String? userScope;
  final Database? _database;
  String get profile => userScope == null ? 'local' : 'user:$userScope';
  Future<Database> get _db async => _database ?? await AppDatabase().database;
  static const maxSamples = 128;
  static const _consentKey = 'metrics_enabled';
  static const _dataKey = 'metrics_v1';

  Future<bool> isEnabled() async {
    final db = await _db;
    return _enabled(db);
  }

  Future<bool> _enabled(DatabaseExecutor db) async {
    final rows = await db.query(
      'local_personalization_state',
      columns: ['value'],
      where: 'profile = ? AND key = ?',
      whereArgs: [profile, _consentKey],
    );
    return rows.isNotEmpty && rows.first['value'] == 'true';
  }

  Future<void> setEnabled(bool enabled) async {
    final db = await _db;
    await db.transaction((txn) async {
      if (!enabled) {
        await txn.delete(
          'local_personalization_state',
          where: 'profile = ? AND key LIKE ?',
          whereArgs: [profile, 'metrics_%'],
        );
      }
      await _write(txn, _consentKey, enabled.toString());
    });
  }

  Future<void> reset() async {
    final db = await _db;
    await db.delete(
      'local_personalization_state',
      where: 'profile = ? AND key = ?',
      whereArgs: [profile, _dataKey],
    );
  }

  Future<Map<String, dynamic>> _read(DatabaseExecutor db) async {
    final rows = await db.query(
      'local_personalization_state',
      columns: ['value'],
      where: 'profile = ? AND key = ?',
      whereArgs: [profile, _dataKey],
    );
    if (rows.isEmpty) return {};
    final decoded = jsonDecode(rows.single['value'] as String);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid diagnostic record');
    }
    final counters = {
      ...PersonalizationEvent.values.map((event) => event.name),
      'lookupCount',
    };
    const timings = {
      'lookupColdMicros',
      'lookupWarmMicros',
      'completionMicros',
    };
    for (final entry in decoded.entries) {
      final value = entry.value;
      if (counters.contains(entry.key)) {
        if (value is! int || value < 0 || value > 1000000000) {
          throw const FormatException('Invalid diagnostic counter');
        }
      } else if (timings.contains(entry.key)) {
        if (value is! List ||
            value.length > maxSamples ||
            value.any(
              (sample) =>
                  sample is! int ||
                  sample < 0 ||
                  sample > const Duration(hours: 1).inMicroseconds,
            )) {
          throw const FormatException('Invalid diagnostic timing');
        }
      } else {
        throw const FormatException('Unknown diagnostic field');
      }
    }
    return decoded;
  }

  Future<void> _write(DatabaseExecutor db, String key, String value) => db
      .insert(
        'local_personalization_state',
        {'profile': profile, 'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace,
      )
      .then((_) {});

  Future<void> _record(String key, {int? micros}) async {
    // Diagnostics must never prevent an entry save or lookup.
    try {
      final db = await _db;
      await db.transaction((txn) async {
        if (!await _enabled(txn)) return;
        final data = await _read(txn);
        if (micros == null) {
          data[key] = ((data[key] as int? ?? 0) + 1).clamp(0, 1000000000);
        } else {
          final samples = List<int>.from(data[key] as List? ?? []);
          samples.add(micros.clamp(0, const Duration(hours: 1).inMicroseconds));
          if (samples.length > maxSamples) samples.removeAt(0);
          data[key] = samples;
          if (key == 'lookupColdMicros' || key == 'lookupWarmMicros') {
            data['lookupCount'] = ((data['lookupCount'] as int? ?? 0) + 1)
                .clamp(0, 1000000000);
          }
        }
        await _write(txn, _dataKey, jsonEncode(data));
      });
    } on Exception catch (error) {
      debugPrint('Local diagnostics write failed: ${error.runtimeType}');
    } on TypeError {
      debugPrint('Local diagnostics contain invalid field types');
    }
  }

  Future<void> event(PersonalizationEvent event) => _record(event.name);

  Future<void> recordLookup(Duration elapsed, {required bool cold}) => _record(
    cold ? 'lookupColdMicros' : 'lookupWarmMicros',
    micros: elapsed.inMicroseconds,
  );

  Future<T> measureLookup<T>(
    Future<T> Function() lookup, {
    required bool cold,
  }) async {
    final watch = Stopwatch()..start();
    try {
      return await lookup();
    } finally {
      watch.stop();
      await recordLookup(watch.elapsed, cold: cold);
    }
  }

  Future<void> recordCompletion(Duration elapsed) =>
      _record('completionMicros', micros: elapsed.inMicroseconds);

  /// Contains only enum counters and bounded duration samples, never profile IDs.
  Future<Map<String, dynamic>> inspect() async {
    final db = await _db;
    return _read(db);
  }
}
