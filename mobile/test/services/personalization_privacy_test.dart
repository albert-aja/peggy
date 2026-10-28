import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/domain/services/backup_restore_service.dart';
import 'package:peggy/domain/services/backup_crypto_engine.dart';
import 'package:peggy/domain/services/local_personalization_lifecycle.dart';
import 'package:peggy/domain/services/personalization_metrics.dart';
import 'package:peggy/presentation/screens/personalization_privacy_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Database db;
  late SharedPreferences prefs;
  late PersonalizationMetrics metrics;
  late LocalPersonalizationLifecycle lifecycle;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() async {
    await AppDatabase().initInMemory();
    db = await AppDatabase().database;
    SharedPreferences.setMockInitialValues({
      'merchant_category_memory_v1_alice': '{"legacy":"private"}',
      'merchant_category_memory_v1_alice_decay': true,
      'merchant_category_memory_v1_bob': '{}',
      'unrelated': true,
    });
    prefs = await SharedPreferences.getInstance();
    metrics = PersonalizationMetrics(userScope: 'alice', database: db);
    lifecycle = LocalPersonalizationLifecycle(
      userScope: 'alice',
      database: db,
      preferences: prefs,
    );
  });
  tearDown(() => AppDatabase().close());

  test(
    'diagnostics default off, profile isolation, disable erases data',
    () async {
      await metrics.event(PersonalizationEvent.suggestionAccepted);
      expect(await metrics.isEnabled(), isFalse);
      expect(await metrics.inspect(), isEmpty);
      await metrics.setEnabled(true);
      await metrics.event(PersonalizationEvent.suggestionAccepted);
      expect((await metrics.inspect())['suggestionAccepted'], 1);
      final other = PersonalizationMetrics(userScope: 'bob', database: db);
      expect(await other.inspect(), isEmpty);
      expect(await other.isEnabled(), isFalse);
      await metrics.setEnabled(false);
      expect(await metrics.inspect(), isEmpty);
      expect(await metrics.isEnabled(), isFalse);
    },
  );

  test('bounded content-free timings and reset retain opt-in', () async {
    await metrics.setEnabled(true);
    for (var index = 0; index < 140; index++) {
      await metrics.recordLookup(Duration(microseconds: index), cold: false);
    }
    final data = await metrics.inspect();
    expect(data['lookupWarmMicros'], hasLength(128));
    expect((data['lookupWarmMicros'] as List).first, 12);
    expect(data['lookupCount'], 140);
    expect(data.keys, unorderedEquals(['lookupWarmMicros', 'lookupCount']));
    expect(await metrics.measureLookup(() async => 42, cold: true), 42);
    await expectLater(
      metrics.measureLookup(() async => throw StateError('test'), cold: false),
      throwsStateError,
    );
    await metrics.reset();
    expect(await metrics.inspect(), isEmpty);
    expect(await metrics.isEnabled(), isTrue);
  });

  test('malformed diagnostic payload reports error; reset recovers', () async {
    await metrics.setEnabled(true);
    await db.insert('local_personalization_state', {
      'profile': 'user:alice',
      'key': 'metrics_v1',
      'value': '{"unexpectedContent":"must not be displayed"}',
    });
    await expectLater(metrics.inspect(), throwsFormatException);
    await metrics.event(PersonalizationEvent.entryStarted);
    await metrics.reset();
    await metrics.event(PersonalizationEvent.entryStarted);
    expect(await metrics.inspect(), {'entryStarted': 1});
  });

  test(
    'purge removes profile stores and legacy, preserves other profiles',
    () async {
      for (final profile in ['user:alice', 'user:bob']) {
        await db.insert('local_personalization_state', {
          'profile': profile,
          'key': 'workflow_v1',
          'value': '{"aliases":{}}',
        });
        await db.insert('local_preference_settings', {
          'profile': profile,
          'enabled': 1,
          'legacy_imported': 1,
        });
      }
      await metrics.setEnabled(true);
      await lifecycle.setForgetOnSignOut(true);
      await lifecycle.beforeSignOut();
      expect(
        await db.query(
          'local_personalization_state',
          where: 'profile = ?',
          whereArgs: ['user:alice'],
        ),
        isEmpty,
      );
      expect(
        await db.query(
          'local_personalization_state',
          where: 'profile = ?',
          whereArgs: ['user:bob'],
        ),
        hasLength(1),
      );
      final settings = await db.query(
        'local_preference_settings',
        where: 'profile = ?',
        whereArgs: ['user:alice'],
      );
      expect(settings.single['enabled'], 0);
      expect(settings.single['legacy_imported'], 1);
      expect(prefs.containsKey('merchant_category_memory_v1_alice'), isFalse);
      expect(
        prefs.containsKey('merchant_category_memory_v1_alice_decay'),
        isFalse,
      );
      expect(prefs.containsKey('merchant_category_memory_v1_bob'), isTrue);
      expect(prefs.getBool('unrelated'), isTrue);
      await lifecycle.purge(); // Retry is idempotent.
    },
  );

  test('signout preserves learning unless explicitly opted in', () async {
    await metrics.setEnabled(true);
    await metrics.event(PersonalizationEvent.entryCompleted);
    await lifecycle.beforeSignOut();
    expect((await metrics.inspect())['entryCompleted'], 1);
  });

  test(
    'encrypted exports exclude workflow, metrics and legacy settings',
    () async {
      await prefs.setString(
        'offline_entry_pockets_v1:alice',
        '[{"id":"device-only"}]',
      );
      await metrics.setEnabled(true);
      await metrics.event(PersonalizationEvent.entryStarted);
      final backup = BackupRestoreService(database: db, preferences: prefs);
      final result = await backup.createEncryptedBackup(
        passphrase: 'test-only-passphrase',
        saveToLocalDisk: false,
      );
      expect(
        result.metadata.tableRecordCounts.keys,
        isNot(contains('local_personalization_state')),
      );
      final summary = await backup.getDatabaseSummary();
      expect(
        (summary['tables'] as Map).keys,
        isNot(contains('local_personalization_state')),
      );
      expect(jsonEncode(await metrics.inspect()), isNot(contains('alice')));
      final payload =
          jsonDecode(
                BackupCryptoEngine.decryptContainer(
                  containerJson: result.containerJson,
                  passphrase: 'test-only-passphrase',
                ),
              )
              as Map<String, dynamic>;
      expect(
        (payload['preferences'] as Map).keys,
        isNot(contains('offline_entry_pockets_v1:alice')),
      );
      (payload['tables'] as Map)['local_personalization_state'] = [
        {'profile': 'user:alice', 'key': 'metrics_enabled', 'value': 'false'},
      ];
      (payload['preferences'] as Map)['merchant_category_memory_v1_alice'] =
          'injected-old-backup';
      (payload['preferences'] as Map)['offline_entry_pockets_v1:alice'] =
          '[{"id":"injected-old-pocket"}]';
      final restored = await backup.restoreFromBackup(
        containerJson: BackupCryptoEngine.encryptContainer(
          plaintext: jsonEncode(payload),
          passphrase: 'test-only-passphrase',
          iterations: 50,
        ),
        passphrase: 'test-only-passphrase',
        createSafetySnapshot: false,
      );
      expect(restored.isSuccess, isTrue);
      expect(await metrics.isEnabled(), isTrue);
      expect(
        prefs.getString('merchant_category_memory_v1_alice'),
        '{"legacy":"private"}',
      );
      expect(
        prefs.getString('offline_entry_pockets_v1:alice'),
        '[{"id":"device-only"}]',
      );
    },
  );

  testWidgets('privacy explains local erasure and requires confirmation', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PersonalizationPrivacyScreen(
          userScope: 'alice',
          metrics: metrics,
          lifecycle: lifecycle,
        ),
      ),
    );
    for (var i = 0; i < 50; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pumpAndSettle();
      final buttons = tester.widgetList<OutlinedButton>(
        find.byType(OutlinedButton),
      );
      if (buttons.any((button) => button.onPressed != null)) break;
    }
    expect(
      find.textContaining('no application-level encryption'),
      findsOneWidget,
    );
    final forget = find.widgetWithText(
      OutlinedButton,
      'Forget this profile’s personalization',
    );
    await tester.ensureVisible(forget);
    await tester.pumpAndSettle();
    await tester.tap(forget);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('does NOT delete your server account'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(prefs.containsKey('merchant_category_memory_v1_alice'), isTrue);
  });
}
