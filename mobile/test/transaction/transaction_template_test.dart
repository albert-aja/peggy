import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:provider/provider.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/transaction_template.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/domain/services/transaction_template_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/widgets/fast_transaction_templates_card.dart';
import 'package:peggy/presentation/widgets/manage_transaction_templates_sheet.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter/services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
      (call) async => null,
    );
    SharedPreferences.setMockInitialValues({});
    await AppDatabase().initInMemory();
  });

  tearDown(() async {
    await AppDatabase().close();
  });

  group('TransactionTemplate Model Tests', () {
    test('serializes to and from Map correctly', () {
      final template = TransactionTemplate(
        id: 'tmpl-101',
        userId: 'user-abc',
        title: 'Daily Kopi Kenangan',
        amount: 22000.0,
        type: TransactionType.expense,
        category: 'food',
        pocketId: 2,
        institution: 'GoPay',
        description: 'Es Kopi Kenangan Mantan Large',
        tags: ['coffee', 'daily'],
        icon: 'coffee',
        colorValue: 0xFF8D6E63,
        useCount: 5,
        isPinned: true,
        sortOrder: 1,
      );

      final map = template.toMap();
      expect(map['id'], 'tmpl-101');
      expect(map['user_id'], 'user-abc');
      expect(map['title'], 'Daily Kopi Kenangan');
      expect(map['amount'], 22000.0);
      expect(map['type'], 'expense');
      expect(map['category'], 'food');
      expect(map['pocket_id'], 2);
      expect(map['institution'], 'GoPay');
      expect(map['description'], 'Es Kopi Kenangan Mantan Large');
      expect(map['is_pinned'], 1);
      expect(map['use_count'], 5);

      final fromMap = TransactionTemplate.fromMap(map);
      expect(fromMap.id, template.id);
      expect(fromMap.title, template.title);
      expect(fromMap.amount, template.amount);
      expect(fromMap.type, template.type);
      expect(fromMap.category, template.category);
      expect(fromMap.tags, ['coffee', 'daily']);
      expect(fromMap.isPinned, isTrue);
      expect(fromMap.useCount, 5);
    });

    test('toTransaction produces valid Transaction with hashtags appended', () {
      final template = TransactionTemplate(
        id: 'tmpl-mrt',
        userId: 'user-1',
        title: 'MRT Commute',
        amount: 14000.0,
        category: 'transport',
        tags: ['commute', 'transport'],
        description: 'Lebak Bulus to Bundaran HI',
      );

      final tx = template.toTransaction(fallbackPocketId: 99);
      expect(tx.title, 'MRT Commute');
      expect(tx.amount, 14000.0);
      expect(tx.category, 'transport');
      expect(tx.pocketId, 99);
      expect(tx.description, contains('#commute'));
      expect(tx.description, contains('#transport'));
      expect(tx.description, contains('Lebak Bulus to Bundaran HI'));
      expect(tx.tags, contains('commute'));
      expect(tx.tags, contains('transport'));
      expect(tx.isExpense, isTrue);
      expect(tx.id.isNotEmpty, isTrue);
    });

    test('copyWith updates properties immutably', () {
      final original = TransactionTemplate(
        id: 't-1',
        title: 'Weekly Futsal',
        amount: 45000.0,
        category: 'entertainment',
      );

      final modified = original.copyWith(
        amount: 50000.0,
        isPinned: true,
        useCount: 1,
      );

      expect(original.amount, 45000.0);
      expect(original.isPinned, isFalse);
      expect(modified.amount, 50000.0);
      expect(modified.isPinned, isTrue);
      expect(modified.useCount, 1);
    });
  });

  group('TransactionTemplateService SQLite Integration Tests', () {
    test('seeds default presets when initial database is empty', () async {
      final service = TransactionTemplateService();
      await service.initialize(userId: 'test_user_seed', forceRefresh: true);

      expect(service.templates.isNotEmpty, isTrue);
      expect(service.templates.length, greaterThanOrEqualTo(5));

      final titles = service.templates.map((t) => t.title).toList();
      expect(titles, contains('Daily Kopi Kenangan'));
      expect(titles, contains('MRT Commute'));
      expect(titles, contains('Weekly Futsal'));
      expect(titles, contains('Makan Siang Warteg'));
      expect(titles, contains('Bensin Pertalite'));
    });

    test('createTemplate persists to database and activeTemplates sorts pinned first', () async {
      final service = TransactionTemplateService();
      await service.initialize(userId: 'test_user_create', forceRefresh: true);

      final newTmpl = TransactionTemplate(
        id: 'tmpl-gym',
        userId: 'test_user_create',
        title: 'Gym Day Pass',
        amount: 75000.0,
        category: 'health',
        isPinned: true,
        tags: ['fitness'],
      );

      final created = await service.createTemplate(newTmpl);
      expect(created.id, 'tmpl-gym');
      expect(service.templates.any((t) => t.id == 'tmpl-gym'), isTrue);

      final active = service.activeTemplates;
      expect(active.first.isPinned, isTrue);
    });

    test('togglePin updates pin status in memory and database', () async {
      final service = TransactionTemplateService();
      await service.initialize(userId: 'test_user_pin', forceRefresh: true);

      final target = service.templates.first;
      final wasPinned = target.isPinned;

      await service.togglePin(target.id);
      final updated = service.templates.firstWhere((t) => t.id == target.id);
      expect(updated.isPinned, !wasPinned);

      await service.togglePin(target.id);
      final reverted = service.templates.firstWhere((t) => t.id == target.id);
      expect(reverted.isPinned, wasPinned);
    });

    test('executeTemplate creates transaction and increments usage counter', () async {
      final service = TransactionTemplateService();
      await service.initialize(userId: 'test_user_exec', forceRefresh: true);

      final tmpl = service.templates.firstWhere((t) => t.title == 'Daily Kopi Kenangan');
      final initialUseCount = tmpl.useCount;

      final tx = await service.executeTemplate(tmpl, pocketId: 1);
      expect(tx.title, 'Daily Kopi Kenangan');
      expect(tx.amount, 22000.0);

      final refreshedTmpl = service.templates.firstWhere((t) => t.id == tmpl.id);
      expect(refreshedTmpl.useCount, initialUseCount + 1);
      expect(refreshedTmpl.lastUsedAt, isNotNull);
    });

    test('deleteTemplate removes preset from database', () async {
      final service = TransactionTemplateService();
      await service.initialize(userId: 'test_user_del', forceRefresh: true);

      final targetId = service.templates.first.id;
      final initialCount = service.templates.length;

      await service.deleteTemplate(targetId);
      expect(service.templates.length, initialCount - 1);
      expect(service.templates.any((t) => t.id == targetId), isFalse);
    });

    test('resetToDefaults restores original default presets', () async {
      final service = TransactionTemplateService();
      await service.initialize(userId: 'test_user_reset', forceRefresh: true);

      // Delete all
      for (final t in List<TransactionTemplate>.from(service.templates)) {
        await service.deleteTemplate(t.id);
      }
      expect(service.templates.isEmpty, isTrue);

      await service.resetToDefaults(userId: 'test_user_reset');
      expect(service.templates.length, greaterThanOrEqualTo(5));
      expect(service.templates.any((t) => t.title == 'Daily Kopi Kenangan'), isTrue);
    });
  });

  group('FastTransactionTemplates UI Widget Tests', () {
    testWidgets('FastTransactionTemplatesCard renders header and presets carousel', (tester) async {
      final service = TransactionTemplateService();
      await tester.runAsync(() async {
        await service.initialize(userId: 'ui_user', forceRefresh: true);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FastTransactionTemplatesCard(
              service: service,
              currency: 'IDR',
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Fast Presets'), findsOneWidget);
      expect(find.text('Manage'), findsOneWidget);
      expect(find.text('Daily Kopi Kenangan'), findsOneWidget);
      expect(find.text('MRT Commute'), findsOneWidget);
    });

    testWidgets('Tapping a preset on FastTransactionTemplatesCard logs transaction and shows SnackBar with Undo', (tester) async {
      final service = TransactionTemplateService();
      await tester.runAsync(() async {
        await service.initialize(userId: 'ui_tap_user', forceRefresh: true);
      });

      bool loggedCallbackFired = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FastTransactionTemplatesCard(
              service: service,
              currency: 'IDR',
              onExecuteTemplate: (tmpl, pocketId) async {
                return tmpl.toTransaction();
              },
              onTransactionLogged: () => loggedCallbackFired = true,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap on Daily Kopi Kenangan
      final kopiCard = find.text('Daily Kopi Kenangan');
      expect(kopiCard, findsOneWidget);

      await tester.tap(kopiCard);
      await tester.pumpAndSettle();

      expect(loggedCallbackFired, isTrue);
      expect(find.textContaining('Logged "Daily Kopi Kenangan"'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);
    });

    testWidgets('ManageTransactionTemplatesSheet renders template management list', (tester) async {
      final service = TransactionTemplateService();
      await tester.runAsync(() async {
        await service.initialize(userId: 'manage_user', forceRefresh: true);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () {
                    ManageTransactionTemplatesSheet.show(
                      context,
                      service: service,
                      currency: 'IDR',
                    );
                  },
                  child: const Text('Open Manager'),
                );
              },
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.tap(find.text('Open Manager'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Fast Presets Manager'), findsOneWidget);
      expect(find.text('Create New Preset'), findsOneWidget);
      expect(find.text('Daily Kopi Kenangan'), findsOneWidget);
    });
  });
}
