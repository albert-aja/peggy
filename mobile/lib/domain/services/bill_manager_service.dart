import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/bill_contract.dart';
import 'package:peggy/data/models/calendar_activity.dart';
import 'package:peggy/data/models/financial_obligation.dart';
import 'package:peggy/data/models/transaction.dart' as ledger;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

/// Account-scoped planning and explicit reconciliation; never writes the ledger.
class BillManagerService {
  final Future<Database> Function() database;
  final String Function() currentUserId;
  final DateTime Function() clock;
  BillManagerService({
    required this.currentUserId,
    Future<Database> Function()? database,
    DateTime Function()? clock,
  }) : database = database ?? (() => AppDatabase().database),
       clock = clock ?? DateTime.now;

  static const _uuid = Uuid();
  static const _billWhere =
      "user_id = ? AND direction = 'outflow' AND type IN ('recurring_bill','subscription','credit_card_due')";

  Future<List<BillContract>> load() async {
    final user = currentUserId();
    final db = await database();
    return db.transaction((tx) => _load(tx, user));
  }

  Future<List<BillContract>> _load(DatabaseExecutor tx, String user) async {
    final rows = await tx.query(
      'local_financial_obligations',
      where: _billWhere,
      whereArgs: [user],
      orderBy: 'series_position, due_date',
    );
    final groups = <String, List<FinancialObligation>>{};
    for (final row in rows) {
      final ob = FinancialObligation.fromMap(row);
      (groups[ob.seriesId ?? ob.id] ??= []).add(ob);
    }
    final metadata = await tx.query(
      'local_bill_contracts',
      where: 'user_id = ?',
      whereArgs: [user],
    );
    final histories = await tx.query(
      'local_bill_price_history',
      where: 'user_id = ?',
      whereArgs: [user],
      orderBy: 'effective_date, recorded_at, rowid',
    );
    final contracts = <BillContract>[];
    final pockets = await tx.query(
      'local_pockets',
      where: 'user_id = ?',
      whereArgs: [user],
    );
    final now = clock();
    for (final group in groups.entries) {
      final occurrences = group.value;
      final template = occurrences.first;
      final meta = metadata.where((row) => row['id'] == group.key).firstOrNull;
      final prices = histories
          .where((row) => row['bill_id'] == group.key)
          .map(
            (row) => BillPrice(
              (row['amount'] as num).toDouble(),
              row['effective_date'] as String,
              row['recorded_at'] as String,
            ),
          )
          .toList();
      final state = meta == null
          ? (occurrences.every((ob) => ob.isCancelled)
                ? BillState.cancelled
                : BillState.active)
          : BillState.values.byName(meta['state'] as String);
      final currency = meta?['currency'] as String? ?? 'IDR';
      final nonIdrPocket = occurrences.any(
        (ob) => pockets.any(
          (p) =>
              p['id'].toString() == ob.pocketId?.toString() &&
              p['currency'] != 'IDR',
        ),
      );
      if (currency != 'IDR' || nonIdrPocket) continue;
      final rule = template.recurrenceRule;
      var effectiveState = state;
      if (rule != null &&
          (state == BillState.active || state == BillState.paused) &&
          template.seriesPosition == 0) {
        if (rule.interval < 1 || rule.interval > 365) {
          throw StateError('Invalid stored bill recurrence');
        }
        final horizon = DateTime(now.year + 1, now.month, now.day);
        var position =
            occurrences
                .map((ob) => ob.seriesPosition)
                .reduce((a, b) => a > b ? a : b) +
            1;
        final provisional = BillContract(
          id: group.key,
          currency: currency,
          state: state,
          occurrences: occurrences,
          prices: prices,
        );
        var generated = 0;
        while (true) {
          final anchor = DateTime.parse(
            template.originalDueDate ?? template.dueDate,
          );
          final date = billOccurrenceDate(anchor, rule, position);
          if (rule.count != null && position >= rule.count! ||
              rule.until != null && billDate(date).compareTo(rule.until!) > 0) {
            break;
          }
          if (date.isAfter(horizon)) {
            break;
          }
          if (++generated > 5000) {
            throw StateError(
              'Bill recurrence needs manual review: excessive backlog',
            );
          }
          final occurrence = template.copyWith(
            id: _uuid.v4(),
            dueDate: billDate(date),
            amount: provisional.amountAt(date),
            seriesPosition: position,
            status: state == BillState.paused
                ? ObligationStatus.paused
                : ObligationStatus.pending,
            linkedTransactionId: null,
            fulfilledAt: null,
            originalDueDate: null,
            isSeriesException: false,
            createdAt: now,
            updatedAt: now,
          );
          await tx.insert('local_financial_obligations', occurrence.toMap());
          occurrences.add(occurrence);
          position++;
        }
        final next = billOccurrenceDate(
          DateTime.parse(template.originalDueDate ?? template.dueDate),
          rule,
          position,
        );
        final ended =
            rule.count != null && position >= rule.count! ||
            rule.until != null && billDate(next).compareTo(rule.until!) > 0;
        if (ended &&
            occurrences.every(
              (ob) => ob.date.isBefore(DateTime(now.year, now.month, now.day)),
            )) {
          effectiveState = BillState.expired;
        }
      } else if (rule == null &&
          occurrences.every((ob) => !isUnresolvedBill(ob))) {
        effectiveState = state == BillState.active ? BillState.expired : state;
      }
      if (effectiveState != state) {
        await tx.insert('local_bill_contracts', {
          'id': group.key,
          'user_id': user,
          'state': effectiveState.name,
          'currency': currency,
          'updated_at': now.toIso8601String(),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      contracts.add(
        BillContract(
          id: group.key,
          currency: currency,
          state: effectiveState,
          occurrences: occurrences,
          prices: prices,
        ),
      );
    }
    return contracts;
  }

  Future<void> create({
    required String title,
    required double amount,
    required DateTime dueDate,
    required ObligationType type,
    RecurrenceRule? recurrence,
    int reminderDays = 1,
  }) async {
    if (title.trim().isEmpty ||
        !amount.isFinite ||
        amount <= 0 ||
        ![
          ObligationType.recurringBill,
          ObligationType.subscription,
          ObligationType.creditCardDue,
        ].contains(type) ||
        reminderDays < 0 ||
        reminderDays > 30 ||
        recurrence != null &&
            (recurrence.interval < 1 ||
                recurrence.interval > 365 ||
                recurrence.count != null && recurrence.count! < 1 ||
                recurrence.until != null &&
                    recurrence.until!.compareTo(billDate(dueDate)) < 0)) {
      throw ArgumentError('Invalid bill details');
    }
    final user = currentUserId();
    final now = clock();
    final id = _uuid.v4();
    final ob = FinancialObligation(
      id: id,
      userId: user,
      title: title.trim(),
      type: type,
      direction: ObligationDirection.outflow,
      amount: amount,
      dueDate: billDate(dueDate),
      category: 'bills',
      recurrenceRule: recurrence,
      seriesId: recurrence == null ? null : id,
      reminderDaysBefore: reminderDays,
      createdAt: now,
      updatedAt: now,
    );
    final db = await database();
    await db.transaction((tx) async {
      await tx.insert('local_financial_obligations', ob.toMap());
      await tx.insert('local_bill_contracts', {
        'id': id,
        'user_id': user,
        'state': 'active',
        'currency': 'IDR',
        'updated_at': now.toIso8601String(),
      });
      await tx.insert('local_bill_price_history', {
        'id': _uuid.v4(),
        'user_id': user,
        'bill_id': id,
        'amount': amount,
        'effective_date': ob.dueDate.compareTo(billDate(now)) < 0
            ? ob.dueDate
            : billDate(now),
        'recorded_at': now.toIso8601String(),
      });
    });
  }

  Future<List<FinancialObligation>> _require(
    DatabaseExecutor tx,
    String user,
    String id,
  ) async {
    final rows = await tx.query(
      'local_financial_obligations',
      where:
          '$_billWhere AND (series_id = ? OR (series_id IS NULL AND id = ?))',
      whereArgs: [user, id, id],
      orderBy: 'series_position',
    );
    if (rows.isEmpty) throw StateError('Bill not found in current account');
    final items = rows.map(FinancialObligation.fromMap).toList();
    final meta = await tx.query(
      'local_bill_contracts',
      where: 'user_id = ? AND id = ?',
      whereArgs: [user, id],
    );
    if (meta.isNotEmpty && meta.single['currency'] != 'IDR') {
      throw StateError('Only IDR bills are supported by this manager');
    }
    final pockets = await tx.query(
      'local_pockets',
      where: 'user_id = ?',
      whereArgs: [user],
    );
    if (items.any(
      (ob) => pockets.any(
        (p) =>
            p['id'].toString() == ob.pocketId?.toString() &&
            p['currency'] != 'IDR',
      ),
    )) {
      throw StateError('Only IDR bills are supported by this manager');
    }
    return items;
  }

  Future<void> changeState(String id, BillState state) async {
    final user = currentUserId();
    final now = clock();
    final db = await database();
    await db.transaction((tx) async {
      await _load(tx, user);
      final items = await _require(tx, user, id);
      final existing = await tx.query(
        'local_bill_contracts',
        where: 'user_id = ? AND id = ?',
        whereArgs: [user, id],
      );
      final old = existing.firstOrNull?['state'] ?? 'active';
      if ((old == 'cancelled' || old == 'expired') && state.name != old) {
        throw StateError(
          'Ended bills cannot be reactivated; create a new bill',
        );
      }
      await tx.insert('local_bill_contracts', {
        'user_id': user,
        'id': id,
        'state': state.name,
        'currency': existing.firstOrNull?['currency'] ?? 'IDR',
        'updated_at': now.toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      for (final ob in items) {
        if (ob.isFulfilled ||
            ob.status == ObligationStatus.skipped ||
            ob.isCancelled ||
            ob.dueDate.compareTo(billDate(now)) < 0) {
          continue;
        }
        if (state == BillState.active && ob.status != ObligationStatus.paused) {
          continue;
        }
        final status = switch (state) {
          BillState.active =>
            ob.originalDueDate != null
                ? ObligationStatus.snoozed
                : ObligationStatus.pending,
          BillState.paused => ObligationStatus.paused,
          BillState.cancelled => ObligationStatus.cancelled,
          BillState.expired => ObligationStatus.expired,
        };
        await tx.update(
          'local_financial_obligations',
          {'status': status.name, 'updated_at': now.toIso8601String()},
          where: 'id = ? AND user_id = ?',
          whereArgs: [ob.id, user],
        );
      }
    });
  }

  Future<void> changePrice(
    String id,
    double amount,
    DateTime effectiveDate,
  ) async {
    if (!amount.isFinite ||
        amount <= 0 ||
        billDate(effectiveDate).compareTo(billDate(clock())) < 0) {
      throw ArgumentError(
        'Price must be positive; effective date cannot be in the past',
      );
    }
    final user = currentUserId();
    final db = await database();
    await db.transaction((tx) async {
      await _load(tx, user);
      final items = await _require(tx, user, id);
      final metadata = await tx.query(
        'local_bill_contracts',
        where: 'user_id = ? AND id = ?',
        whereArgs: [user, id],
      );
      if (metadata.firstOrNull?['state'] == 'cancelled' ||
          metadata.firstOrNull?['state'] == 'expired') {
        throw StateError('Cannot change price of an ended bill');
      }
      final now = clock().toIso8601String();
      if ((await tx.query(
        'local_bill_price_history',
        where: 'user_id = ? AND bill_id = ?',
        whereArgs: [user, id],
      )).isEmpty) {
        await tx.insert('local_bill_price_history', {
          'id': _uuid.v4(),
          'user_id': user,
          'bill_id': id,
          'amount': items.first.amount,
          'effective_date': items.first.dueDate.compareTo(billDate(clock())) < 0
              ? items.first.dueDate
              : billDate(clock()),
          'recorded_at': now,
        });
      }
      await tx.insert('local_bill_price_history', {
        'id': _uuid.v4(),
        'user_id': user,
        'bill_id': id,
        'amount': amount,
        'effective_date': billDate(effectiveDate),
        'recorded_at': now,
      });
      final prices = await tx.query(
        'local_bill_price_history',
        where: 'user_id = ? AND bill_id = ?',
        whereArgs: [user, id],
        orderBy: 'effective_date, recorded_at, rowid',
      );
      for (final ob in items.where(
        (ob) =>
            !ob.isFulfilled &&
            !ob.isCancelled &&
            !ob.isSeriesException &&
            ob.dueDate.compareTo(billDate(clock())) >= 0,
      )) {
        final applicable = prices
            .where(
              (row) =>
                  (row['effective_date'] as String).compareTo(ob.dueDate) <= 0,
            )
            .lastOrNull;
        if (applicable != null) {
          await tx.update(
            'local_financial_obligations',
            {'amount': applicable['amount'], 'updated_at': now},
            where: 'id = ? AND user_id = ?',
            whereArgs: [ob.id, user],
          );
        }
      }
    });
  }

  Future<List<ledger.Transaction>> paymentCandidates() async {
    final db = await database();
    final user = currentUserId();
    final rows = await db.rawQuery(
      '''
      SELECT t.* FROM local_transactions t
      JOIN local_pockets p ON p.id = CAST(t.pocket_id AS TEXT) AND p.user_id = t.user_id
      WHERE t.user_id = ? AND t.type = 'expense' AND t.status = 'completed'
        AND t.is_deleted = 0 AND p.currency = 'IDR' AND p.is_deleted = 0
        AND NOT EXISTS (SELECT 1 FROM local_financial_obligations o
          WHERE o.user_id = t.user_id AND o.linked_transaction_id = t.id)
        AND t.amount > 0
      ORDER BY t.date DESC
    ''',
      [user],
    );
    return rows
        .map(ledger.Transaction.fromMap)
        .where((tx) => tx.amount.isFinite)
        .toList();
  }

  Future<void> linkPayment(String obligationId, String transactionId) async {
    final user = currentUserId();
    final db = await database();
    await db.transaction((tx) async {
      final rows = await tx.query(
        'local_financial_obligations',
        where: '$_billWhere AND id = ?',
        whereArgs: [user, obligationId],
      );
      if (rows.isEmpty ||
          !isUnresolvedBill(FinancialObligation.fromMap(rows.single))) {
        throw StateError('Bill is no longer outstanding');
      }
      final ob = FinancialObligation.fromMap(rows.single);
      await _require(tx, user, ob.seriesId ?? ob.id);
      final candidates = await tx.rawQuery(
        '''
        SELECT t.id, t.amount FROM local_transactions t JOIN local_pockets p
        ON p.id = CAST(t.pocket_id AS TEXT) AND p.user_id = t.user_id
        WHERE t.id = ? AND t.user_id = ? AND t.type = 'expense' AND t.status = 'completed'
          AND t.amount > 0
          AND t.is_deleted = 0 AND p.currency = 'IDR' AND p.is_deleted = 0
          AND NOT EXISTS (SELECT 1 FROM local_financial_obligations o
            WHERE o.user_id = ? AND o.linked_transaction_id = t.id)
      ''',
        [transactionId, user, user],
      );
      if (candidates.isEmpty ||
          !(candidates.single['amount'] as num).isFinite) {
        throw StateError('Payment is unavailable or already linked');
      }
      await tx.update(
        'local_financial_obligations',
        {
          'status': 'fulfilled',
          'linked_transaction_id': transactionId,
          'fulfilled_at': clock().toIso8601String(),
          'updated_at': clock().toIso8601String(),
        },
        where: 'id = ? AND user_id = ?',
        whereArgs: [obligationId, user],
      );
    });
  }

  Future<Map<String, ledger.Transaction>> linkedPayments() async {
    final db = await database();
    final rows = await db.rawQuery(
      '''SELECT DISTINCT t.* FROM local_transactions t
      JOIN local_financial_obligations o ON o.linked_transaction_id = t.id AND o.user_id = t.user_id
      JOIN local_pockets p ON p.id = CAST(t.pocket_id AS TEXT) AND p.user_id = t.user_id
        AND p.currency = 'IDR' AND p.is_deleted = 0
      WHERE o.user_id = ?''',
      [currentUserId()],
    );
    return {
      for (final row in rows)
        (row['id'] as String): ledger.Transaction.fromMap(row),
    };
  }

  Future<List<FinancialObligation>> claimReminders() async {
    final user = currentUserId();
    final db = await database();
    final now = clock();
    final today = DateTime(now.year, now.month, now.day);
    return db.transaction((tx) async {
      final contracts = await _load(tx, user);
      final result = <FinancialObligation>[];
      for (final ob in contracts.expand((contract) => contract.occurrences)) {
        if (!isUnresolvedBill(ob) ||
            ob.date.isAfter(
              DateTime(
                today.year,
                today.month,
                today.day + ob.reminderDaysBefore,
              ),
            )) {
          continue;
        }
        final phase = ob.date.isBefore(today)
            ? 'overdue'
            : ob.date == today
            ? 'due'
            : 'upcoming';
        final inserted = await tx.rawInsert(
          '''INSERT OR IGNORE INTO local_bill_reminders
          (user_id, obligation_id, due_date, phase) VALUES (?, ?, ?, ?)''',
          [user, ob.id, ob.dueDate, phase],
        );
        final changes = Sqflite.firstIntValue(
          await tx.rawQuery('SELECT changes()'),
        );
        if (inserted >= 0 && changes == 1) result.add(ob);
      }
      return result;
    });
  }
}
