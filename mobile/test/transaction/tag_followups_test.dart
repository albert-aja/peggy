import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:peggy/core/utils/tag_utils.dart';
import 'package:peggy/core/utils/csv_file_export.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_transaction_repository.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/transaction_category_split.dart';
import 'package:peggy/data/models/transaction_search_filter.dart';
import 'package:peggy/domain/services/tag_budget_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/domain/services/notification_service.dart';
import 'package:peggy/presentation/widgets/tag_autocomplete.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final repository = LocalTransactionRepository();
  late TransactionService service;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(envString: 'API_BASE_URL=http://localhost:8080');
  });
  setUp(() async {
    await AppDatabase().initInMemory();
    SharedPreferences.setMockInitialValues({});
    service = TransactionService(repository: repository)
      ..setExplicitUserId('guest_user');
  });
  tearDown(() => AppDatabase().close());

  Transaction transaction(
    String id, {
    String user = 'guest_user',
    String? note = '#old',
  }) {
    return Transaction(
      id: id,
      userId: user,
      title: 'Lunch',
      amount: 100,
      category: 'food',
      type: TransactionType.expense,
      date: DateTime(2026, 6, 15),
      description: note,
      splits: [
        TransactionCategorySplit(
          id: 's$id',
          transactionId: id,
          category: 'food',
          amount: 100,
          note: '#old #work',
        ),
      ],
    );
  }

  test(
    'rewrite uses exact tokens, validates names and respects length limit',
    () {
      expect(
        TagUtils.rewrite('Hello #Old #older page#old', 'old', 'new'),
        'Hello #new #older page#old',
      );
      expect(TagUtils.rewrite('#old #work', 'old', null), ' #work');
      expect(TagUtils.extract('#${'a' * 41}'), isEmpty);
      expect(
        () => TagUtils.rewrite('#old', 'old', 'two words'),
        throwsArgumentError,
      );
    },
  );

  test('all-tags survives saved filter serialization', () {
    final tx = transaction('1');
    const filter = TransactionSearchFilter(
      tags: {'#OLD', 'work'},
      tagMatchMode: TagMatchMode.all,
    );
    expect(
      TransactionSearchFilter.fromJson(filter.toJson()).matches(tx),
      isTrue,
    );
    expect(filter.copyWith(tags: {'old', 'missing'}).matches(tx), isFalse);
  });

  test(
    'bulk rewrite covers more than cache limit, split notes and only active user; undo restores',
    () async {
      await repository.saveServerTransactions([
        for (var i = 0; i < 501; i++) transaction('$i'),
        transaction('other', user: 'someone_else'),
      ]);
      final originals = await service.rewriteTag('old', 'work');
      expect(originals, hasLength(501));
      final updated = await service.getStoredTransactions();
      expect(
        updated.every((tx) => tx.description == '#work' && tx.tags.length == 1),
        isTrue,
      );
      expect(
        (await repository.getById('other', 'someone_else'))!.description,
        '#old',
      );
      expect(await repository.getPendingCount('guest_user'), 501);
      expect((await repository.getAuditHistory('0')).single.balanceDelta, 0);
      await service.undoTagRewrite(originals);
      expect(
        (await repository.getById('0', 'guest_user'))!.description,
        '#old',
      );
      expect(
        (await repository.getSplitsForTransaction('0')).single.note,
        '#old #work',
      );
    },
  );

  test(
    'undo rejects subsequent edits without partially restoring notes',
    () async {
      await repository.saveServerTransactions([
        transaction('a'),
        transaction('b'),
      ]);
      final originals = await service.rewriteTag('old', 'new');
      final b = (await repository.getById('b', 'guest_user'))!;
      await repository.saveServerTransactions([
        b.copyWith(version: b.version + 1),
      ]);
      await expectLater(service.undoTagRewrite(originals), throwsStateError);
      expect(
        (await repository.getById('a', 'guest_user'))!.description,
        '#new',
      );
    },
  );

  test(
    'budgets persist per profile and alert once at 80% and 100% each month',
    () async {
      const budgets = TagBudgetService('guest_user');
      await budgets.setCap('work', 125);
      expect(await const TagBudgetService('other').load(), isEmpty);
      final before = NotificationService().localNotifications.length;
      await budgets.checkAlerts([transaction('a')], now: DateTime(2026, 6, 20));
      expect(NotificationService().localNotifications.length, before + 1);
      await budgets.checkAlerts([transaction('a')], now: DateTime(2026, 6, 20));
      expect(NotificationService().localNotifications.length, before + 1);
      await budgets.checkAlerts([
        transaction('a'),
        transaction('b'),
      ], now: DateTime(2026, 6, 20));
      expect(NotificationService().localNotifications.length, before + 2);
      await expectLater(budgets.setCap('work', -1), throwsArgumentError);
    },
  );

  test('split-only edits preserve null transaction notes through undo', () async {
    await repository.saveServerTransactions([transaction('split', note: null)]);
    final originals = await service.rewriteTag('old', null);
    expect((await repository.getById('split', 'guest_user'))!.description, isNull);
    await service.undoTagRewrite(originals);
    expect((await repository.getById('split', 'guest_user'))!.description, isNull);
  });

  test('CSV quotes fields, tags and formula-like text', () {
    final csv = CsvFileExport.encode([
      ['Tags', 'Note', 'Amount'],
      ['#work #trip', '=1+2,"quoted"', 12],
    ]);
    expect(csv, contains('"#work #trip"'));
    expect(csv, contains('"\'=1+2,""quoted"""'));
  });

  testWidgets(
    'autocomplete replaces hashtag at caret, retaining surrounding text',
    (tester) async {
      final controller = TextEditingController(text: 'Lunch #wo tomorrow');
      controller.selection = const TextSelection.collapsed(offset: 9);
      var selected = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TagAutocomplete(
              controller: controller,
              tags: const ['work', 'trip'],
              onSelected: () => selected = true,
            ),
          ),
        ),
      );
      expect(find.text('#work'), findsOneWidget);
      expect(find.text('#trip'), findsNothing);
      await tester.tap(find.text('#work'));
      await tester.pump();
      expect(controller.text, 'Lunch #work tomorrow');
      expect(selected, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
    },
  );

}
