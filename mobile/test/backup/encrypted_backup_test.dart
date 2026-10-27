import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:peggy/data/models/encrypted_backup_models.dart';
import 'package:peggy/domain/services/backup_crypto_engine.dart';
import 'package:peggy/domain/services/backup_restore_service.dart';
import 'package:peggy/presentation/screens/encrypted_backup_restore_screen.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('BackupCryptoEngine Tests', () {
    const testSecret = 'SuperSecurePassphrase123!';
    const testPlaintext = '{"message": "Peggy confidential financial ledger", "balance": 9500000}';

    test('PBKDF2 key derivation produces deterministic 64-byte keys for same salt and pass', () {
      final salt = Uint8List.fromList(List.generate(32, (i) => i));
      final key1 = BackupCryptoEngine.pbkdf2Derive(passphrase: testSecret, salt: salt, iterations: 100);
      final key2 = BackupCryptoEngine.pbkdf2Derive(passphrase: testSecret, salt: salt, iterations: 100);

      expect(key1.length, equals(64));
      expect(key1, equals(key2));
    });

    test('Encryption & Decryption roundtrip succeeds with correct passphrase', () {
      final containerJson = BackupCryptoEngine.encryptContainer(
        plaintext: testPlaintext,
        passphrase: testSecret,
        hint: 'My favorite bank',
        iterations: 200, // fast iterations for tests
      );

      expect(containerJson, contains(BackupCryptoEngine.magicHeader));
      expect(containerJson, contains('AES-256-CBC'));
      expect(containerJson, contains('My favorite bank'));

      final decrypted = BackupCryptoEngine.decryptContainer(
        containerJson: containerJson,
        passphrase: testSecret,
      );

      expect(decrypted, equals(testPlaintext));
    });

    test('Decryption fails with BackupDecryptionException when passphrase is wrong', () {
      final containerJson = BackupCryptoEngine.encryptContainer(
        plaintext: testPlaintext,
        passphrase: testSecret,
        iterations: 200,
      );

      expect(
        () => BackupCryptoEngine.decryptContainer(
          containerJson: containerJson,
          passphrase: 'WrongPassword456',
        ),
        throwsA(isA<BackupDecryptionException>()),
      );
    });

    test('Decryption fails when ciphertext is tampered (HMAC validation prevents corruption)', () {
      final containerJson = BackupCryptoEngine.encryptContainer(
        plaintext: testPlaintext,
        passphrase: testSecret,
        iterations: 200,
      );

      final map = jsonDecode(containerJson) as Map<String, dynamic>;
      // Tamper 1 character of ciphertext
      final ct = map['ciphertext'] as String;
      map['ciphertext'] = ct.substring(1) + ct[0];
      final tamperedJson = jsonEncode(map);

      expect(
        () => BackupCryptoEngine.decryptContainer(
          containerJson: tamperedJson,
          passphrase: testSecret,
        ),
        throwsA(isA<BackupDecryptionException>()),
      );
    });

    test('Header inspection extracts unencrypted metadata without decrypting payload', () {
      final containerJson = BackupCryptoEngine.encryptContainer(
        plaintext: testPlaintext,
        passphrase: testSecret,
        hint: 'Secret Hint 99',
        unencryptedMetadata: {'records': 15, 'version': '1.0.0'},
        iterations: 200,
      );

      final header = BackupCryptoEngine.inspectHeader(containerJson);
      expect(header['magic'], equals(BackupCryptoEngine.magicHeader));
      expect(header['cipher'], equals('AES-256-CBC'));
      expect(header['hint'], equals('Secret Hint 99'));
      expect(header['metadata']['records'], equals(15));
    });
  });

  group('Encrypted Backup Models Tests', () {
    test('BackupMetadata serialization & deserialization works', () {
      final meta = BackupMetadata(
        backupVersion: '1.0.0',
        appVersion: '1.0.0+1',
        databaseVersion: 13,
        createdAt: DateTime(2026, 10, 23, 14, 0),
        scope: BackupScope.full,
        platform: 'Android',
        totalTables: 2,
        totalRecords: 10,
        totalPreferences: 4,
        tableRecordCounts: {'local_transactions': 8, 'local_pockets': 2},
        hint: 'My hint',
      );

      final json = meta.toJson();
      final roundtrip = BackupMetadata.fromJson(json);

      expect(roundtrip.backupVersion, equals('1.0.0'));
      expect(roundtrip.scope, equals(BackupScope.full));
      expect(roundtrip.totalRecords, equals(10));
      expect(roundtrip.tableRecordCounts['local_transactions'], equals(8));
      expect(roundtrip.hint, equals('My hint'));
    });

    test('BackupPayload serialization & deserialization preserves nested tables and prefs', () {
      final meta = BackupMetadata(
        backupVersion: '1.0.0',
        appVersion: '1.0.0',
        databaseVersion: 13,
        createdAt: DateTime.now(),
        scope: BackupScope.full,
        platform: 'Windows',
        totalTables: 1,
        totalRecords: 1,
        totalPreferences: 1,
        tableRecordCounts: {'local_pockets': 1},
      );

      final payload = BackupPayload(
        metadata: meta,
        tables: {
          'local_pockets': [
            {'id': 'pkt-1', 'name': 'Main Cash', 'balance': 500000.0}
          ]
        },
        preferences: {'currency': 'IDR', 'is_dark_mode': true},
      );

      final json = payload.toJson();
      final roundtrip = BackupPayload.fromJson(json);

      expect(roundtrip.tables['local_pockets']?.first['id'], equals('pkt-1'));
      expect(roundtrip.preferences['currency'], equals('IDR'));
      expect(roundtrip.preferences['is_dark_mode'], isTrue);
    });
  });

  group('BackupRestoreService In-Memory SQLite Tests', () {
    late Database testDb;
    late Directory tempBackupDir;

    setUp(() async {
      tempBackupDir = await Directory.systemTemp.createTemp('peggy_backup_test_');

      testDb = await databaseFactory.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, version) async {
            await db.execute('''
              CREATE TABLE local_transactions (
                id TEXT PRIMARY KEY,
                user_id TEXT NOT NULL,
                title TEXT NOT NULL,
                amount REAL NOT NULL,
                type TEXT NOT NULL,
                category TEXT NOT NULL,
                date TEXT NOT NULL
              )
            ''');
            await db.execute('''
              CREATE TABLE local_pockets (
                id TEXT PRIMARY KEY,
                user_id TEXT NOT NULL,
                name TEXT NOT NULL,
                balance REAL NOT NULL
              )
            ''');
          },
        ),
      );

      // Seed sample data
      await testDb.insert('local_pockets', {
        'id': 'pkt_wallet_1',
        'user_id': 'usr_albert',
        'name': 'Gopay Wallet',
        'balance': 250000.0,
      });

      await testDb.insert('local_transactions', {
        'id': 'tx_lunch_01',
        'user_id': 'usr_albert',
        'title': 'Nasi Padang Lunch',
        'amount': 35000.0,
        'type': 'expense',
        'category': 'Food & Drinks',
        'date': '2026-10-23',
      });
      await testDb.insert('local_transactions', {
        'id': 'tx_salary_02',
        'user_id': 'usr_albert',
        'title': 'Salary Transfer',
        'amount': 15000000.0,
        'type': 'income',
        'category': 'Salary',
        'date': '2026-10-23',
      });

      SharedPreferences.setMockInitialValues({
        'theme_mode': 'dark',
        'base_currency': 'IDR',
        'biometric_enabled': true,
      });
    });

    tearDown(() async {
      await testDb.close();
      if (tempBackupDir.existsSync()) {
        tempBackupDir.deleteSync(recursive: true);
      }
    });

    test('personalization is excluded from backup and never imported on restore', () async {
      await testDb.execute('CREATE TABLE local_preference_evidence (id TEXT PRIMARY KEY, value TEXT)');
      await testDb.insert('local_preference_evidence', {'id': 'local', 'value': 'private note'});
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('merchant_category_memory_v1_local', 'local-only');
      final service = BackupRestoreService(
        database: testDb, preferences: prefs, storageDirectory: tempBackupDir.path,
      );
      final backup = await service.createEncryptedBackup(
          passphrase: 'local-memory-backup-test', saveToLocalDisk: false);
      final decoded = jsonDecode(BackupCryptoEngine.decryptContainer(
          containerJson: backup.containerJson,
          passphrase: 'local-memory-backup-test')) as Map<String, dynamic>;
      final tables = decoded['tables'] as Map<String, dynamic>;
      final preferences = decoded['preferences'] as Map<String, dynamic>;
      expect(tables.containsKey('local_preference_evidence'), isFalse);
      expect(preferences.containsKey('merchant_category_memory_v1_local'), isFalse);
      // Simulate an older/external backup that does include personalization.
      tables['local_preference_evidence'] = [{'id': 'foreign', 'value': 'another device'}];
      preferences['merchant_category_memory_v1_local'] = 'foreign-memory';
      final external = BackupCryptoEngine.encryptContainer(
          plaintext: jsonEncode(decoded), passphrase: 'external-memory-test',
          iterations: 200);
      final restored = await service.restoreFromBackup(
          containerJson: external, passphrase: 'external-memory-test',
          strategy: RestoreStrategy.replace, createSafetySnapshot: false);
      expect(restored.isSuccess, isTrue);
      expect(await testDb.query('local_preference_evidence'),
          [{'id': 'local', 'value': 'private note'}]);
      expect(prefs.getString('merchant_category_memory_v1_local'), 'local-only');
    });

    test('getDatabaseSummary correctly counts active SQLite rows and preferences', () async {
      final prefs = await SharedPreferences.getInstance();
      final service = BackupRestoreService(
        database: testDb,
        preferences: prefs,
        storageDirectory: tempBackupDir.path,
      );

      final summary = await service.getDatabaseSummary();
      expect(summary['total_tables'], equals(2));
      expect(summary['total_db_records'], equals(3)); // 2 tx + 1 pocket
      expect(summary['preferences_count'], equals(3));
      expect(summary['tables']['local_transactions'], equals(2));
      expect(summary['tables']['local_pockets'], equals(1));
    });

    test('createEncryptedBackup generates valid AES-256 container and saves to disk', () async {
      final prefs = await SharedPreferences.getInstance();
      final service = BackupRestoreService(
        database: testDb,
        preferences: prefs,
        storageDirectory: tempBackupDir.path,
      );

      final result = await service.createEncryptedBackup(
        passphrase: 'MasterPassphrase123!',
        hint: 'Test Hint',
        scope: BackupScope.full,
        saveToLocalDisk: true,
      );

      expect(result.savedFilePath, isNotNull);
      expect(File(result.savedFilePath!).existsSync(), isTrue);
      expect(result.metadata.totalRecords, equals(3));
      expect(result.metadata.totalPreferences, equals(3));
      expect(result.metadata.hint, equals('Test Hint'));
    });

    test('inspectBackup succeeds with valid passphrase and fails with invalid passphrase', () async {
      final prefs = await SharedPreferences.getInstance();
      final service = BackupRestoreService(
        database: testDb,
        preferences: prefs,
        storageDirectory: tempBackupDir.path,
      );

      final backup = await service.createEncryptedBackup(
        passphrase: 'ValidPassphrase99',
        hint: 'My hint',
        scope: BackupScope.full,
      );

      // 1. Valid inspect
      final validInspect = await service.inspectBackup(
        containerJson: backup.containerJson,
        passphrase: 'ValidPassphrase99',
      );
      expect(validInspect.isSuccess, isTrue);
      expect(validInspect.isPassphraseValid, isTrue);
      expect(validInspect.metadata?.totalRecords, equals(3));
      expect(validInspect.metadata?.tableRecordCounts['local_transactions'], equals(2));

      // 2. Invalid inspect
      final invalidInspect = await service.inspectBackup(
        containerJson: backup.containerJson,
        passphrase: 'WrongPassphrase',
      );
      expect(invalidInspect.isSuccess, isFalse);
      expect(invalidInspect.isPassphraseValid, isFalse);
      expect(invalidInspect.errorMessage, contains('Authentication failed'));
    });

    test('restoreFromBackup with Replace strategy wipes and restores active state', () async {
      final prefs = await SharedPreferences.getInstance();
      final service = BackupRestoreService(
        database: testDb,
        preferences: prefs,
        storageDirectory: tempBackupDir.path,
      );

      // Create backup containing 2 tx and 1 pocket
      final backup = await service.createEncryptedBackup(
        passphrase: 'RestorePassphrase123',
        scope: BackupScope.full,
      );

      // Mutate state: delete all transactions, insert a new temporary transaction
      await testDb.delete('local_transactions');
      await testDb.insert('local_transactions', {
        'id': 'tx_temp_99',
        'user_id': 'usr_other',
        'title': 'New Mutated Item',
        'amount': 999.0,
        'type': 'expense',
        'category': 'Misc',
        'date': '2026-10-23',
      });
      await prefs.setString('base_currency', 'USD');

      var currentSummary = await service.getDatabaseSummary();
      expect(currentSummary['tables']['local_transactions'], equals(1));
      expect(prefs.getString('base_currency'), equals('USD'));

      // Execute Restore
      final restoreRes = await service.restoreFromBackup(
        containerJson: backup.containerJson,
        passphrase: 'RestorePassphrase123',
        strategy: RestoreStrategy.replace,
        createSafetySnapshot: true,
      );

      expect(restoreRes.isSuccess, isTrue);
      expect(restoreRes.totalRestoredRecords, equals(3));
      expect(restoreRes.safetySnapshotPath, isNotNull);

      // Verify active state is cleanly restored
      final restoredSummary = await service.getDatabaseSummary();
      expect(restoredSummary['tables']['local_transactions'], equals(2));
      final txRows = await testDb.query('local_transactions');
      expect(txRows.any((r) => r['id'] == 'tx_lunch_01'), isTrue);
      expect(txRows.any((r) => r['id'] == 'tx_salary_02'), isTrue);
      expect(txRows.any((r) => r['id'] == 'tx_temp_99'), isFalse); // wiped by replace

      expect(prefs.getString('base_currency'), equals('IDR'));
    });

    test('restoreFromBackup with Merge strategy preserves non-conflicting records', () async {
      final prefs = await SharedPreferences.getInstance();
      final service = BackupRestoreService(
        database: testDb,
        preferences: prefs,
        storageDirectory: tempBackupDir.path,
      );

      final backup = await service.createEncryptedBackup(
        passphrase: 'MergePassphrase123',
        scope: BackupScope.full,
      );

      // Add a non-conflicting new record
      await testDb.insert('local_transactions', {
        'id': 'tx_non_conflicting_new',
        'user_id': 'usr_albert',
        'title': 'Unsaved Coffee',
        'amount': 25000.0,
        'type': 'expense',
        'category': 'Food & Drinks',
        'date': '2026-10-23',
      });

      final restoreRes = await service.restoreFromBackup(
        containerJson: backup.containerJson,
        passphrase: 'MergePassphrase123',
        strategy: RestoreStrategy.merge,
        createSafetySnapshot: false,
      );

      expect(restoreRes.isSuccess, isTrue);

      final txRows = await testDb.query('local_transactions');
      // Should contain 2 restored + 1 non-conflicting new = 3 rows
      expect(txRows.length, equals(3));
      expect(txRows.any((r) => r['id'] == 'tx_non_conflicting_new'), isTrue);
    });

    test('listLocalSnapshots and deleteSnapshot work smoothly', () async {
      final prefs = await SharedPreferences.getInstance();
      final service = BackupRestoreService(
        database: testDb,
        preferences: prefs,
        storageDirectory: tempBackupDir.path,
      );

      await service.createEncryptedBackup(
        passphrase: 'Pass1',
        hint: 'Snapshot Alpha',
        saveToLocalDisk: true,
      );

      final list = await service.listLocalSnapshots();
      expect(list.isNotEmpty, isTrue);
      expect(list.first.hint, equals('Snapshot Alpha'));

      final deleted = await service.deleteSnapshot(list.first.filePath);
      expect(deleted, isTrue);

      final listAfter = await service.listLocalSnapshots();
      expect(listAfter.isEmpty, isTrue);
    });
  });

  group('EncryptedBackupRestoreScreen Widget Tests', () {
    late Database testDb;
    late Directory tempBackupDir;

    setUp(() async {
      tempBackupDir = await Directory.systemTemp.createTemp('peggy_ui_test_');

      testDb = await databaseFactory.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, version) async {
            await db.execute('''
              CREATE TABLE local_transactions (
                id TEXT PRIMARY KEY,
                user_id TEXT NOT NULL,
                title TEXT NOT NULL,
                amount REAL NOT NULL,
                type TEXT NOT NULL,
                category TEXT NOT NULL,
                date TEXT NOT NULL
              )
            ''');
          },
        ),
      );

      await testDb.insert('local_transactions', {
        'id': 'tx_1',
        'user_id': 'u1',
        'title': 'Test Item',
        'amount': 50000.0,
        'type': 'expense',
        'category': 'General',
        'date': '2026-10-23',
      });

      SharedPreferences.setMockInitialValues({'theme': 'dark'});
    });

    tearDown(() async {
      await testDb.close();
      if (tempBackupDir.existsSync()) {
        tempBackupDir.deleteSync(recursive: true);
      }
    });

    testWidgets('Screen renders hero header, tabs, and database state summary', (tester) async {
      final prefs = await SharedPreferences.getInstance();
      final service = BackupRestoreService(
        database: testDb,
        preferences: prefs,
        storageDirectory: tempBackupDir.path,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: EncryptedBackupRestoreScreen(backupService: service),
        ),
      );

      await tester.runAsync(() async {
        await Future.delayed(const Duration(milliseconds: 200));
      });
      await tester.pump();

      expect(find.text('Encrypted Backup & Restore'), findsOneWidget);
      expect(find.text('AES-256 On-Device Snapshot Engine'), findsOneWidget);
      expect(find.text('AES-256-CBC'), findsOneWidget);
      expect(find.text('PBKDF2 10,000 Iterations'), findsOneWidget);
      expect(find.text('Create'), findsOneWidget);
      expect(find.text('Restore'), findsOneWidget);
      expect(find.text('Snapshots'), findsOneWidget);
      expect(find.text('SQLite Tables'), findsOneWidget);
    });

    testWidgets('Switching tabs to Restore displays file source actions and passphrase input', (tester) async {
      final prefs = await SharedPreferences.getInstance();
      final service = BackupRestoreService(
        database: testDb,
        preferences: prefs,
        storageDirectory: tempBackupDir.path,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: EncryptedBackupRestoreScreen(backupService: service),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Tap Restore Tab
      await tester.tap(find.text('Restore'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Pick .peggybak File'), findsOneWidget);
      expect(find.text('Paste Container'), findsOneWidget);
      expect(find.text('Inspect & Decrypt Snapshot'), findsOneWidget);
    });
  });
}
