import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/encrypted_backup_models.dart';
import 'package:peggy/domain/services/backup_crypto_engine.dart';
import 'package:peggy/domain/services/offline_entry_pocket_cache.dart';

/// Service responsible for orchestrating AES-256 encrypted backups
/// and atomic restoration of SQLite database and SharedPreferences.
class BackupRestoreService {
  static bool _excludedPreference(String key) =>
      key.startsWith('merchant_category_memory_v1_') ||
      OfflineEntryPocketCache.isBackupExcludedKey(key);
  final Database? _injectedDatabase;
  final SharedPreferences? _injectedPrefs;
  final String? _injectedStorageDirectory;

  BackupRestoreService({
    Database? database,
    SharedPreferences? preferences,
    String? storageDirectory,
  })  : _injectedDatabase = database,
        _injectedPrefs = preferences,
        _injectedStorageDirectory = storageDirectory;

  Future<Database> _getDb() async {
    if (_injectedDatabase != null) return _injectedDatabase!;
    return await AppDatabase().database;
  }

  Future<SharedPreferences> _getPrefs() async {
    if (_injectedPrefs != null) return _injectedPrefs!;
    return await SharedPreferences.getInstance();
  }

  Future<Directory> _getBackupDirectory() async {
    if (_injectedStorageDirectory != null) {
      final dir = Directory(_injectedStorageDirectory!);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    }
    final appDocs = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(appDocs.path, 'peggy_backups'));
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    return backupDir;
  }

  /// Get summary of active local database tables and preferences
  Future<Map<String, dynamic>> getDatabaseSummary() async {
    final db = await _getDb();
    final prefs = await _getPrefs();

    final tableNames = await _getUserTableNames(db);
    final tableCounts = <String, int>{};
    int totalDbRecords = 0;

    for (final table in tableNames) {
      try {
        final countRes = await db.rawQuery('SELECT COUNT(*) as count FROM "$table"');
        final count = (countRes.first['count'] as num?)?.toInt() ?? 0;
        tableCounts[table] = count;
        totalDbRecords += count;
      } catch (_) {}
    }

    final prefsKeys = prefs.getKeys()
        .where((key) => !_excludedPreference(key)).length;

    return {
      'tables': tableCounts,
      'total_tables': tableNames.length,
      'total_db_records': totalDbRecords,
      'preferences_count': prefsKeys,
    };
  }

  /// Generate an AES-256 encrypted backup snapshot
  Future<({BackupMetadata metadata, String containerJson, String? savedFilePath})> createEncryptedBackup({
    required String passphrase,
    String? hint,
    BackupScope scope = BackupScope.full,
    bool saveToLocalDisk = true,
  }) async {
    if (passphrase.trim().isEmpty) {
      throw ArgumentError('Passphrase cannot be empty');
    }

    final db = await _getDb();
    final prefs = await _getPrefs();

    // 1. Gather Tables
    final tablesMap = <String, List<Map<String, dynamic>>>{};
    final tableCounts = <String, int>{};
    int totalRecords = 0;

    if (scope == BackupScope.full || scope == BackupScope.databaseOnly) {
      final tableNames = await _getUserTableNames(db);
      for (final table in tableNames) {
        try {
          final rows = await db.query(table);
          tablesMap[table] = rows;
          tableCounts[table] = rows.length;
          totalRecords += rows.length;
        } catch (_) {}
      }
    }

    // 2. Gather Preferences
    final prefsMap = <String, dynamic>{};
    if (scope == BackupScope.full || scope == BackupScope.preferencesOnly) {
      final keys = prefs.getKeys();
      for (final key in keys) {
        if (_excludedPreference(key)) continue;
        prefsMap[key] = prefs.get(key);
      }
    }

    // 3. Build Metadata
    final now = DateTime.now();
    final rawPayloadMap = {
      'scope': scope.name,
      'exported_at': now.toIso8601String(),
      'tables': tablesMap,
      'preferences': prefsMap,
    };
    final payloadJsonString = jsonEncode(rawPayloadMap);
    final payloadChecksum = sha256.convert(utf8.encode(payloadJsonString)).toString();

    final metadata = BackupMetadata(
      backupVersion: '1.0.0',
      appVersion: '1.0.0+1',
      databaseVersion: 13,
      createdAt: now,
      scope: scope,
      platform: Platform.isAndroid ? 'Android' : (Platform.isIOS ? 'iOS' : Platform.operatingSystem),
      totalTables: tablesMap.keys.length,
      totalRecords: totalRecords,
      totalPreferences: prefsMap.keys.length,
      tableRecordCounts: tableCounts,
      sha256Checksum: payloadChecksum,
      hint: hint,
    );

    final fullPayload = BackupPayload(
      metadata: metadata,
      tables: tablesMap,
      preferences: prefsMap,
    );

    // 4. Encrypt with AES-256
    final plaintext = jsonEncode(fullPayload.toJson());
    final unencryptedMeta = {
      'scope': scope.name,
      'tables_count': tablesMap.keys.length,
      'records_count': totalRecords,
      'prefs_count': prefsMap.keys.length,
      'created_at': now.toIso8601String(),
      'checksum': payloadChecksum,
    };

    final containerJson = BackupCryptoEngine.encryptContainer(
      plaintext: plaintext,
      passphrase: passphrase,
      hint: hint,
      unencryptedMetadata: unencryptedMeta,
    );

    String? savedFilePath;
    if (saveToLocalDisk) {
      final dir = await _getBackupDirectory();
      final formatter = DateFormat('yyyyMMdd_HHmmss');
      final fileName = 'peggy_backup_${formatter.format(now)}.peggybak';
      final file = File(p.join(dir.path, fileName));
      await file.writeAsString(containerJson, flush: true);
      savedFilePath = file.path;
    }

    return (
      metadata: metadata,
      containerJson: containerJson,
      savedFilePath: savedFilePath,
    );
  }

  /// Inspect and decrypt a backup without modifying the active database
  Future<BackupInspectionResult> inspectBackup({
    required String containerJson,
    required String passphrase,
  }) async {
    final bytesLength = utf8.encode(containerJson).length;

    // First, inspect unencrypted header
    Map<String, dynamic> headerInfo;
    try {
      headerInfo = BackupCryptoEngine.inspectHeader(containerJson);
    } catch (e) {
      return BackupInspectionResult(
        isPassphraseValid: false,
        headerInfo: const {},
        totalBytes: bytesLength,
        errorMessage: 'Invalid Peggy backup file: ${e.toString()}',
      );
    }

    // Next, attempt decryption
    try {
      final decryptedPlaintext = BackupCryptoEngine.decryptContainer(
        containerJson: containerJson,
        passphrase: passphrase,
      );

      final payloadMap = jsonDecode(decryptedPlaintext) as Map<String, dynamic>;
      final payload = BackupPayload.fromJson(payloadMap);

      return BackupInspectionResult(
        isPassphraseValid: true,
        metadata: payload.metadata,
        headerInfo: headerInfo,
        totalBytes: bytesLength,
      );
    } on BackupDecryptionException catch (e) {
      return BackupInspectionResult(
        isPassphraseValid: false,
        headerInfo: headerInfo,
        totalBytes: bytesLength,
        errorMessage: e.message,
      );
    } catch (e) {
      return BackupInspectionResult(
        isPassphraseValid: false,
        headerInfo: headerInfo,
        totalBytes: bytesLength,
        errorMessage: 'Decryption failed: ${e.toString()}',
      );
    }
  }

  /// Restore database tables and preferences from an encrypted backup container
  Future<RestoreResult> restoreFromBackup({
    required String containerJson,
    required String passphrase,
    RestoreStrategy strategy = RestoreStrategy.replace,
    bool createSafetySnapshot = true,
  }) async {
    final startTime = DateTime.now();

    // 1. Decrypt and parse payload
    BackupPayload payload;
    try {
      final plaintext = BackupCryptoEngine.decryptContainer(
        containerJson: containerJson,
        passphrase: passphrase,
      );
      final payloadMap = jsonDecode(plaintext) as Map<String, dynamic>;
      payload = BackupPayload.fromJson(payloadMap);
    } catch (e) {
      return RestoreResult(
        isSuccess: false,
        strategy: strategy,
        restoredTableCounts: const {},
        totalRestoredRecords: 0,
        restoredPreferencesCount: 0,
        durationMs: DateTime.now().difference(startTime).inMilliseconds,
        errorMessage: e.toString(),
      );
    }

    // 2. Create Safety Snapshot before touching the database
    String? safetySnapshotPath;
    if (createSafetySnapshot) {
      try {
        final safety = await createEncryptedBackup(
          passphrase: 'safety_rollback_${DateTime.now().millisecondsSinceEpoch}',
          hint: 'Automatic Safety Snapshot prior to restore on ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}',
          scope: BackupScope.full,
          saveToLocalDisk: true,
        );
        safetySnapshotPath = safety.savedFilePath;
      } catch (_) {}
    }

    // 3. Atomically restore SQLite Database inside a transaction
    final db = await _getDb();
    final restoredCounts = <String, int>{};
    int totalRestored = 0;

    try {
      await db.transaction((txn) async {
        for (final entry in payload.tables.entries) {
          final tableName = entry.key;
          if (tableName.startsWith('local_preference_') ||
              tableName == 'local_personalization_state') continue;
          final rows = entry.value;

          // Verify if table exists in current database schema
          final exists = await _tableExists(txn, tableName);
          if (!exists) continue;

          if (strategy == RestoreStrategy.replace) {
            await txn.delete(tableName);
          }

          int insertedForTable = 0;
          for (final row in rows) {
            if (strategy == RestoreStrategy.replace) {
              await txn.insert(tableName, row, conflictAlgorithm: ConflictAlgorithm.replace);
            } else {
              // Merge strategy: upsert
              await txn.insert(tableName, row, conflictAlgorithm: ConflictAlgorithm.replace);
            }
            insertedForTable++;
            totalRestored++;
          }
          restoredCounts[tableName] = insertedForTable;
        }
      });
    } catch (e) {
      return RestoreResult(
        isSuccess: false,
        strategy: strategy,
        restoredTableCounts: restoredCounts,
        totalRestoredRecords: totalRestored,
        restoredPreferencesCount: 0,
        safetySnapshotPath: safetySnapshotPath,
        durationMs: DateTime.now().difference(startTime).inMilliseconds,
        errorMessage: 'Database transaction failed during restore: ${e.toString()}',
      );
    }

    // 4. Restore SharedPreferences
    int restoredPrefsCount = 0;
    try {
      final prefs = await _getPrefs();
      if (strategy == RestoreStrategy.replace) {
        for (final key in prefs.getKeys()) {
          if (!_excludedPreference(key)) {
            await prefs.remove(key);
          }
        }
      }

      for (final entry in payload.preferences.entries) {
        final key = entry.key;
        if (_excludedPreference(key)) continue;
        final val = entry.value;

        if (val is bool) {
          await prefs.setBool(key, val);
        } else if (val is int) {
          await prefs.setInt(key, val);
        } else if (val is double) {
          await prefs.setDouble(key, val);
        } else if (val is String) {
          await prefs.setString(key, val);
        } else if (val is List) {
          await prefs.setStringList(key, val.map((e) => e.toString()).toList());
        }
        restoredPrefsCount++;
      }
    } catch (e) {
      // Preferences warning, but DB already committed
    }

    final duration = DateTime.now().difference(startTime).inMilliseconds;
    return RestoreResult(
      isSuccess: true,
      strategy: strategy,
      restoredTableCounts: restoredCounts,
      totalRestoredRecords: totalRestored,
      restoredPreferencesCount: restoredPrefsCount,
      safetySnapshotPath: safetySnapshotPath,
      durationMs: duration,
    );
  }

  /// List all local `.peggybak` snapshots stored on device
  Future<List<LocalBackupSnapshotItem>> listLocalSnapshots() async {
    final dir = await _getBackupDirectory();
    final files = dir.listSync().whereType<File>().where((f) => f.path.endsWith('.peggybak')).toList();

    // Sort descending by modified date
    files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));

    final list = <LocalBackupSnapshotItem>[];
    for (final file in files) {
      try {
        final content = await file.readAsString();
        final stat = file.statSync();
        final header = BackupCryptoEngine.inspectHeader(content);
        final fileName = p.basename(file.path);
        final isAuto = fileName.contains('safety_rollback') || (header['hint']?.toString().contains('Safety Snapshot') ?? false);

        list.add(LocalBackupSnapshotItem(
          filePath: file.path,
          fileName: fileName,
          fileSizeBytes: stat.size,
          createdAt: DateTime.tryParse(header['createdAt'] ?? '') ?? stat.modified,
          isAutoSafety: isAuto,
          hint: header['hint'] as String?,
          unencryptedMeta: header['metadata'] as Map<String, dynamic>?,
        ));
      } catch (_) {
        // Corrupted file, still show as raw entry
        final stat = file.statSync();
        list.add(LocalBackupSnapshotItem(
          filePath: file.path,
          fileName: p.basename(file.path),
          fileSizeBytes: stat.size,
          createdAt: stat.modified,
          isAutoSafety: false,
        ));
      }
    }
    return list;
  }

  /// Delete a local snapshot file
  Future<bool> deleteSnapshot(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Helper to get user tables dynamically from sqlite_master
  Future<List<String>> _getUserTableNames(DatabaseExecutor db) async {
    final result = await db.rawQuery('''
      SELECT name FROM sqlite_master 
      WHERE type='table' 
        AND name NOT LIKE 'sqlite_%' 
        AND name NOT LIKE 'android_metadata'
        AND name NOT IN ('local_preference_evidence', 'local_preference_settings',
                         'local_personalization_state')
      ORDER BY name ASC;
    ''');
    return result.map((r) => r['name'] as String).toList();
  }

  Future<bool> _tableExists(DatabaseExecutor db, String tableName) async {
    final res = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
      [tableName],
    );
    return res.isNotEmpty;
  }
}
