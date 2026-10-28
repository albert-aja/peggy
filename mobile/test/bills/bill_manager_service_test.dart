import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/bill_contract.dart';
import 'package:peggy/data/models/calendar_activity.dart';
import 'package:peggy/data/models/financial_obligation.dart';
import 'package:peggy/data/models/transaction.dart' as ledger;
import 'package:peggy/domain/services/bill_manager_service.dart';
import 'package:peggy/domain/services/backup_restore_service.dart';
import 'package:peggy/data/models/encrypted_backup_models.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Database db;
  late BillManagerService service;
  late DateTime now;
  late String user;
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() async {
    await AppDatabase().initInMemory();
    db = await AppDatabase().database;
    now = DateTime(2026, 1, 15, 12);
    user = 'alice';
    service = BillManagerService(
      database: () async => db,
      currentUserId: () => user,
      clock: () => now,
    );
  });
  tearDown(() async {
    await AppDatabase().close();
  });

  Future<String> create({
    String title = 'Internet',
    double amount = 100,
    DateTime? date,
    RecurrenceRule? rule = const RecurrenceRule(freq: RecurrenceFreq.monthly),
  }) async {
    await service.create(
      title: title,
      amount: amount,
      dueDate: date ?? DateTime(2026, 1, 31),
      type: ObligationType.subscription,
      recurrence: rule,
    );
    return (await service.load())
        .firstWhere((bill) => bill.template.title == title)
        .id;
  }

  Future<void> pocket({
    String id = '1',
    String owner = 'alice',
    String currency = 'IDR',
  }) async {
    await db.insert('local_pockets', {
      'id': id,
      'user_id': owner,
      'name': 'Wallet',
      'type': 'cash',
      'balance': 1000000,
      'currency': currency,
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    });
  }

  Future<void> payment(
    String id, {
    String owner = 'alice',
    int pocketId = 1,
    String status = 'completed',
    bool deleted = false,
    ledger.TransactionType type = ledger.TransactionType.expense,
    double amount = 110,
  }) async {
    await db.insert(
      'local_transactions',
      ledger.Transaction(
        id: id,
        title: 'Paid internet',
        amount: amount,
        type: type,
        category: 'bills',
        date: now,
        userId: owner,
        pocketId: pocketId,
        status: status,
        isDeleted: deleted,
      ).toMap(),
    );
  }

  Future<List<List<Map<String, Object?>>>> ledgerSnapshot() async => [
    await db.query('local_transactions', orderBy: 'id'),
    await db.query('local_pockets', orderBy: 'id'),
    await db.query('sync_outbox', orderBy: 'operation_id'),
  ];

  test(
    'monthly anchors preserve January 31; repeated load is idempotent and rolls forward',
    () async {
      await create();
      var bill = (await service.load()).single;
      expect(bill.occurrences.take(3).map((ob) => ob.dueDate), [
        '2026-01-31',
        '2026-02-28',
        '2026-03-31',
      ]);
      final count = bill.occurrences.length;
      expect((await service.load()).single.occurrences.length, count);
      now = DateTime(2026, 8, 1);
      bill = (await service.load()).single;
      expect(bill.occurrences.last.dueDate, '2027-07-31');
      expect(
        bill.occurrences.map((ob) => ob.seriesPosition).toSet().length,
        bill.occurrences.length,
      );
    },
  );

  test('annual leap-day anchors and interval normalized cost', () async {
    now = DateTime(2024, 2, 1);
    await create(
      amount: 1200,
      date: DateTime(2024, 2, 29),
      rule: const RecurrenceRule(freq: RecurrenceFreq.yearly),
    );
    now = DateTime(2027, 3, 1);
    final bill = (await service.load()).single;
    expect(bill.occurrences.map((ob) => ob.dueDate), [
      '2024-02-29',
      '2025-02-28',
      '2026-02-28',
      '2027-02-28',
      '2028-02-29',
    ]);
    expect(bill.monthlyEquivalent(now), 100);
    expect(
      billOccurrenceDate(
        DateTime(2026, 1, 31),
        const RecurrenceRule(freq: RecurrenceFreq.monthly, interval: 2),
        1,
      ),
      DateTime(2026, 3, 31),
    );
    expect(
      billOccurrenceDate(
        DateTime(2026, 1, 31),
        const RecurrenceRule(freq: RecurrenceFreq.weekly, interval: 2),
        1,
      ),
      DateTime(2026, 2, 14),
    );
  });

  test(
    'count and until bounds persist expiry but keep overdue debt unresolved',
    () async {
      final id = await create(
        rule: const RecurrenceRule(freq: RecurrenceFreq.monthly, count: 2),
      );
      expect((await service.load()).single.occurrences.length, 2);
      now = DateTime(2026, 3, 1);
      final bill = (await service.load()).single;
      expect(bill.state, BillState.expired);
      expect(bill.occurrences.every((ob) => ob.isOverdueAt(now)), isTrue);
      await expectLater(
        service.changeState(id, BillState.active),
        throwsStateError,
      );
      await expectLater(
        service.changeState(id, BillState.paused),
        throwsStateError,
      );
      await expectLater(service.changePrice(id, 50, now), throwsStateError);
      await create(
        title: 'Until',
        rule: const RecurrenceRule(
          freq: RecurrenceFreq.monthly,
          until: '2026-03-31',
        ),
      );
      expect(
        (await service.load())
            .firstWhere((bill) => bill.template.title == 'Until')
            .occurrences
            .map((ob) => ob.dueDate),
        ['2026-01-31', '2026-02-28', '2026-03-31'],
      );
    },
  );

  test(
    'pause extends coverage without backfilled debts; resume only future paused occurrences',
    () async {
      final id = await create(date: DateTime(2026, 1, 1));
      await pocket();
      await payment('paid');
      var bill = (await service.load()).single;
      await service.linkPayment(bill.occurrences[1].id, 'paid');
      await service.changeState(id, BillState.paused);
      now = DateTime(2029, 6, 15);
      await service.changeState(id, BillState.active);
      bill = (await service.load()).single;
      expect(bill.occurrences.first.isOverdueAt(now), isTrue);
      expect(bill.occurrences[1].isFulfilled, isTrue);
      expect(
        bill.occurrences
            .where(
              (ob) =>
                  ob.dueDate.compareTo('2026-03-01') >= 0 &&
                  ob.dueDate.compareTo('2029-06-15') < 0,
            )
            .every((ob) => ob.status == ObligationStatus.paused),
        isTrue,
      );
      expect(
        bill.occurrences
            .where((ob) => ob.dueDate.compareTo('2029-06-15') >= 0)
            .every((ob) => ob.status == ObligationStatus.pending),
        isTrue,
      );
      expect(bill.occurrences.last.dueDate, '2030-06-01');
    },
  );

  test(
    'active no-op preserves snoozes; cancelled and expired suppress future rollover',
    () async {
      final id = await create();
      var bill = (await service.load()).single;
      final root = bill.template;
      await db.update(
        'local_financial_obligations',
        {
          'due_date': '2026-02-05',
          'original_due_date': root.dueDate,
          'status': 'snoozed',
        },
        where: 'id = ?',
        whereArgs: [root.id],
      );
      await service.changeState(id, BillState.active);
      bill = (await service.load()).single;
      expect(bill.template.status, ObligationStatus.snoozed);
      await service.changeState(id, BillState.paused);
      await service.changeState(id, BillState.active);
      expect(
        (await service.load()).single.template.status,
        ObligationStatus.snoozed,
      );
      now = DateTime(2026, 8, 1);
      expect(
        (await service.load()).single.occurrences.last.dueDate,
        '2027-07-31',
      );
      await service.changeState(id, BillState.cancelled);
      final count = (await service.load()).single.occurrences.length;
      now = DateTime(2029);
      expect((await service.load()).single.occurrences.length, count);
      await expectLater(
        service.changeState(id, BillState.active),
        throwsStateError,
      );
      expect((await service.load()).single.monthlyEquivalent(now), 0);
      await expectLater(
        service.changeState(id, BillState.paused),
        throwsStateError,
      );
    },
  );

  test(
    'price history applies effective dates, preserves paid, overdue and exceptions',
    () async {
      final id = await create(date: DateTime(2026, 1, 1));
      final initial = (await service.load()).single;
      await pocket();
      await payment('paid');
      await service.linkPayment(initial.occurrences[1].id, 'paid');
      await db.update(
        'local_financial_obligations',
        {'is_series_exception': 1, 'amount': 77},
        where: 'id = ?',
        whereArgs: [initial.occurrences[3].id],
      );
      await service.changePrice(id, 130, DateTime(2026, 3, 1));
      await service.changePrice(id, 120, now);
      final bill = (await service.load()).single;
      expect(bill.prices.map((price) => price.amount), [100, 120, 130]);
      expect(bill.occurrences.take(5).map((ob) => ob.amount), [
        100,
        100,
        130,
        77,
        130,
      ]);
      expect(bill.amountAt(DateTime(2026, 2)), 120);
      expect(bill.amountAt(DateTime(2026, 3)), 130);
      await expectLater(
        service.changePrice(id, 50, DateTime(2026, 1, 1)),
        throwsArgumentError,
      );
      await expectLater(
        service.changePrice(id, double.nan, now),
        throwsArgumentError,
      );
    },
  );

  test(
    'one-off paid bills expire and contribute no recurring equivalent',
    () async {
      await pocket();
      await payment('one');
      await create(rule: null);
      var bill = (await service.load()).single;
      expect(bill.monthlyEquivalent(now), 0);
      await service.linkPayment(bill.template.id, 'one');
      bill = (await service.load()).single;
      expect(bill.state, BillState.expired);
      expect(
        (await service.linkedPayments())['one']!.amount - bill.template.amount,
        10,
      );
    },
  );

  test(
    'price changed before first due date is not reverted by initial price baseline',
    () async {
      final id = await create();
      await service.changePrice(id, 150, now);
      final bill = (await service.load()).single;
      expect(bill.occurrences.every((ob) => ob.amount == 150), isTrue);
      expect(bill.amountAt(DateTime(2026, 2)), 150);
      await db.delete('local_bill_price_history');
      await service.changePrice(id, 175, now);
      expect(
        (await service.load()).single.occurrences.every(
          (ob) => ob.amount == 175,
        ),
        isTrue,
      );
    },
  );

  test(
    'lifecycle, generation, price and payment linking never mutate ledger, balances or outbox',
    () async {
      await pocket();
      await payment('one');
      final before = await ledgerSnapshot();
      final id = await create();
      await service.changePrice(id, 125, now);
      await service.changeState(id, BillState.paused);
      await service.changeState(id, BillState.active);
      await service.linkPayment(
        (await service.load()).single.template.id,
        'one',
      );
      await service.claimReminders();
      await service.changeState(id, BillState.cancelled);
      expect(await ledgerSnapshot(), before);
    },
  );

  test(
    'reconciliation rejects ineligible, reused and foreign payments, shows invalidated links',
    () async {
      await create();
      final bill = (await service.load()).single;
      await pocket();
      await pocket(id: '2', owner: 'bob');
      await pocket(id: '3', currency: 'USD');
      await pocket(id: '4');
      await db.update(
        'local_pockets',
        {'is_deleted': 1},
        where: 'id = ?',
        whereArgs: ['4'],
      );
      await payment('valid');
      await payment('foreign', owner: 'bob', pocketId: 2);
      await payment('dollars', pocketId: 3);
      await payment('deletedPocket', pocketId: 4);
      await payment('missingPocket', pocketId: 999);
      await payment('void', status: 'voided');
      await payment('pending', status: 'pending');
      await payment('deleted', deleted: true);
      await payment('income', type: ledger.TransactionType.income);
      await payment('zero', amount: 0);
      expect((await service.paymentCandidates()).map((tx) => tx.id), ['valid']);
      for (final id in [
        'foreign',
        'dollars',
        'deletedPocket',
        'missingPocket',
        'void',
        'pending',
        'deleted',
        'income',
        'zero',
      ]) {
        await expectLater(
          service.linkPayment(bill.template.id, id),
          throwsStateError,
        );
      }
      await service.linkPayment(bill.template.id, 'valid');
      await expectLater(
        service.linkPayment(bill.occurrences[1].id, 'valid'),
        throwsStateError,
      );
      await expectLater(
        service.linkPayment(bill.template.id, 'valid'),
        throwsStateError,
      );
      expect(await service.paymentCandidates(), isEmpty);
      await db.update(
        'local_transactions',
        {'status': 'voided', 'is_deleted': 1},
        where: 'id = ?',
        whereArgs: ['valid'],
      );
      expect((await service.linkedPayments())['valid']!.isDeleted, isTrue);
      await db.update(
        'local_pockets',
        {'currency': 'USD'},
        where: 'id = ?',
        whereArgs: ['1'],
      );
      expect(await service.linkedPayments(), isEmpty);
    },
  );

  test('account scoping protects all manager reads and writes', () async {
    final id = await create();
    final occurrence = (await service.load()).single.template.id;
    await pocket();
    await payment('alice-payment');
    user = 'bob';
    expect(await service.load(), isEmpty);
    expect(await service.paymentCandidates(), isEmpty);
    expect(await service.linkedPayments(), isEmpty);
    expect(await service.claimReminders(), isEmpty);
    await expectLater(
      service.changeState(id, BillState.paused),
      throwsStateError,
    );
    await expectLater(service.changePrice(id, 99, now), throwsStateError);
    await expectLater(
      service.linkPayment(occurrence, 'alice-payment'),
      throwsStateError,
    );
    await create(title: 'Bob');
    expect((await service.load()).single.template.userId, 'bob');
    user = 'alice';
    expect((await service.load()).single.template.title, 'Internet');
  });

  test(
    'legacy bills included; foreign currency bills excluded and cannot reconcile',
    () async {
      final id = await create();
      await db.delete('local_bill_contracts');
      await db.delete('local_bill_price_history');
      expect((await service.load()).single.prices, isEmpty);
      await service.changePrice(id, 120, now);
      expect((await service.load()).single.prices.length, 2);
      await pocket(currency: 'USD');
      await db.update('local_financial_obligations', {'pocket_id': 1});
      expect(await service.load(), isEmpty);
      await expectLater(
        service.changeState(id, BillState.paused),
        throwsStateError,
      );
      await expectLater(service.changePrice(id, 140, now), throwsStateError);
      await expectLater(service.linkPayment(id, 'unknown'), throwsStateError);
      expect(await service.claimReminders(), isEmpty);
    },
  );

  test(
    'foreground reminder phases deduplicate per account/date and exclude inactive bills',
    () async {
      final id = await create(date: DateTime(2026, 1, 16));
      expect((await service.claimReminders()).length, 1);
      expect(await service.claimReminders(), isEmpty);
      now = DateTime(2026, 1, 16);
      expect((await service.claimReminders()).length, 1);
      now = DateTime(2026, 1, 17);
      expect((await service.claimReminders()).length, 1);
      expect(await service.claimReminders(), isEmpty);
      await service.changeState(id, BillState.paused);
      now = DateTime(2026, 2, 16);
      expect(await service.claimReminders(), isEmpty);
      await service.changeState(id, BillState.active);
      expect((await service.claimReminders()).length, 1);
      user = 'bob';
      await create(title: 'Bob due', date: now, rule: null);
      expect((await service.claimReminders()).single.title, 'Bob due');
    },
  );

  test('invalid input fails explicitly without partial inserts', () async {
    for (final amount in [0.0, -1.0, double.infinity, double.nan]) {
      await expectLater(
        service.create(
          title: 'bad',
          amount: amount,
          dueDate: now,
          type: ObligationType.subscription,
        ),
        throwsArgumentError,
      );
    }
    await expectLater(
      service.create(
        title: '',
        amount: 10,
        dueDate: now,
        type: ObligationType.subscription,
      ),
      throwsArgumentError,
    );
    await expectLater(
      create(
        rule: const RecurrenceRule(freq: RecurrenceFreq.monthly, interval: 0),
      ),
      throwsArgumentError,
    );
    await expectLater(
      create(
        rule: const RecurrenceRule(freq: RecurrenceFreq.monthly, count: 0),
      ),
      throwsArgumentError,
    );
    await expectLater(
      create(
        rule: const RecurrenceRule(
          freq: RecurrenceFreq.monthly,
          until: '2025-01-01',
        ),
      ),
      throwsArgumentError,
    );
    expect(await db.query('local_financial_obligations'), isEmpty);
    expect(await db.query('local_bill_contracts'), isEmpty);
  });

  test(
    'version 22 upgrade preserves obligations and creates manager tables',
    () async {
      final temp = await Directory.systemTemp.createTemp(
        'peggy-bills-migration-',
      );
      try {
        await AppDatabase().initAtDirectory(temp.path);
        db = await AppDatabase().database;
        final id = await create(rule: null);
        for (final table in [
          'local_bill_contracts',
          'local_bill_price_history',
          'local_bill_reminders',
        ]) {
          await db.execute('DROP TABLE $table');
        }
        await db.setVersion(22);
        await AppDatabase().close();
        await AppDatabase().initAtDirectory(temp.path);
        db = await AppDatabase().database;
        expect(await db.getVersion(), 23);
        expect((await service.load()).single.id, id);
        expect(await db.query('local_bill_contracts'), isEmpty);
        expect(await db.query('local_bill_price_history'), isEmpty);
        expect(await db.query('local_bill_reminders'), isEmpty);
        await service.changePrice(id, 150, now);
        expect((await service.load()).single.prices.length, 2);
      } finally {
        await AppDatabase().close();
        await temp.delete(recursive: true);
      }
    },
  );

  test(
    'encrypted backup replace restores lifecycle, price history and reminder dedup',
    () async {
      SharedPreferences.setMockInitialValues({});
      final temp = await Directory.systemTemp.createTemp('peggy-bills-backup-');
      try {
        await create(date: now);
        final id = (await service.load()).single.id;
        await service.changePrice(id, 150, now);
        await service.claimReminders();
        await service.changeState(id, BillState.paused);
        final before = [
          await db.query('local_bill_contracts'),
          await db.query('local_bill_price_history'),
          await db.query('local_bill_reminders'),
          await db.query('local_financial_obligations'),
        ];
        final backupService = BackupRestoreService(
          database: db,
          preferences: await SharedPreferences.getInstance(),
          storageDirectory: temp.path,
        );
        final backup = await backupService.createEncryptedBackup(
          passphrase: 'bill-test-passphrase',
          scope: BackupScope.databaseOnly,
          saveToLocalDisk: false,
        );
        await service.changeState(id, BillState.cancelled);
        await db.delete('local_bill_reminders');
        final restored = await backupService.restoreFromBackup(
          containerJson: backup.containerJson,
          passphrase: 'bill-test-passphrase',
          strategy: RestoreStrategy.replace,
          createSafetySnapshot: false,
        );
        expect(restored.isSuccess, isTrue);
        expect([
          await db.query('local_bill_contracts'),
          await db.query('local_bill_price_history'),
          await db.query('local_bill_reminders'),
          await db.query('local_financial_obligations'),
        ], before);
        expect((await service.load()).single.state, BillState.paused);
      } finally {
        await temp.delete(recursive: true);
      }
    },
  );
}
