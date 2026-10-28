import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/local_workflow_memory.dart';
import 'package:peggy/domain/services/scheduler_service.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/presentation/screens/local_personalization_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final secure = <String, String>{};
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
          (call) async {
            final arguments = Map<String, dynamic>.from(call.arguments as Map);
            final key = arguments['key'] as String?;
            if (call.method == 'read') return secure[key];
            if (call.method == 'write') {
              secure[key!] = arguments['value'] as String;
            }
            return null;
          },
        );
  });
  setUp(() async {
    secure.clear();
    SharedPreferences.setMockInitialValues({});
    await AppDatabase().initInMemory();
    SchedulerService().clearRulesForTesting();
  });
  tearDown(() => AppDatabase().close());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 20));
      if (find.byType(CircularProgressIndicator).evaluate().isEmpty &&
          !tester.binding.hasScheduledFrame) {
        break;
      }
    }
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: LocalPersonalizationScreen(),
      ),
    );
    await settle(tester);
  }

  Future<void> seed(WidgetTester tester) async {
    await tester.runAsync(() async {
      final db = await AppDatabase().database;
      await db.insert(
        'local_pockets',
        const Pocket(
          id: '1',
          name: 'Cash',
          type: PocketType.cash,
          balance: 1000,
        ).toMap(userId: 'guest_user'),
      );
      for (var i = 1; i <= 4; i++) {
        await db.insert(
          'local_transactions',
          Transaction(
            id: '$i',
            userId: 'guest_user',
            title: 'Local Laundry',
            amount: 100,
            type: TransactionType.expense,
            category: 'food',
            pocketId: 1,
            date: DateTime.now().subtract(Duration(days: i)),
          ).toMap(),
        );
      }
    });
  }

  testWidgets('cold start abstains and disabling hides all advisory patterns', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('No sufficiently stable pattern.'), findsOneWidget);
    expect(SchedulerService().rules, isEmpty);
    await tester.tap(find.byType(SwitchListTile));
    await settle(tester);
    expect(find.text('Possible recurring entries'), findsNothing);
    final db = await tester.runAsync(() => AppDatabase().database);
    final outbox = await tester.runAsync(() => db!.query('sync_outbox'));
    expect(outbox, isEmpty);
  });

  testWidgets(
    'reviewing recurring pattern never executes or schedules until explicit save',
    (tester) async {
      await seed(tester);
      await open(tester);
      expect(find.text('Review draft'), findsOneWidget);
      expect(SchedulerService().rules, isEmpty);
      await tester.tap(find.text('Review draft'));
      await tester.pumpAndSettle();
      expect(find.textContaining('paused schedule'), findsOneWidget);
      expect(SchedulerService().rules, isEmpty);
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
      expect(SchedulerService().rules, isEmpty);
      await tester.pageBack();
      await settle(tester);
      await tester.tap(find.text('Review draft'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save').last);
      await settle(tester);
      expect(SchedulerService().rules, hasLength(1));
      final rule = SchedulerService().rules.single;
      expect(rule.isActive, isFalse);
      expect(rule.pocketId, 1);
      expect(rule.currency, 'IDR');
      final counts = await tester.runAsync(() async {
        final db = await AppDatabase().database;
        return [
          (await db.query('local_transactions')).length,
          (await db.query('sync_outbox')).length,
        ];
      });
      expect(counts, [4, 0]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'explicit alias is inspectable and forgettable without ledger edits',
    (tester) async {
      await seed(tester);
      await open(tester);
      await tester.ensureVisible(find.text('Add alias'));
      await tester.tap(find.text('Add alias'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Weekly wash');
      await tester.tap(find.text('Save alias'));
      await settle(tester);
      expect(
        await tester.runAsync(
          () => LocalWorkflowMemory().resolveQuery('weekly wash'),
        ),
        'Local Laundry',
      );
      await tester.ensureVisible(find.byTooltip('Forget alias'));
      await tester.tap(find.byTooltip('Forget alias'));
      await settle(tester);
      expect(
        await tester.runAsync(() => LocalWorkflowMemory().aliases()),
        isEmpty,
      );
    },
  );
}
