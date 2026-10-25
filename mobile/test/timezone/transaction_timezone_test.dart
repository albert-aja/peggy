import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/sync_outbox_item.dart';

void main() {
  group('Transaction Timezone Normalization Tests', () {
    test('Transaction.toJson() always serializes dates to UTC ending with Z', () {
      final tx = Transaction(
        id: 'tx-tz-1',
        title: 'Coffee',
        amount: 35000.0,
        type: TransactionType.expense,
        category: 'Food',
        date: DateTime(2026, 10, 24, 20, 30, 0), // Local time
      );

      final json = tx.toJson();
      final dateStr = json['date'] as String;
      expect(dateStr.endsWith('Z'), isTrue);

      final createdAtStr = json['created_at'] as String;
      expect(createdAtStr.endsWith('Z'), isTrue);
    });

    test('Transaction.fromJson() parses UTC date and converts to local display time', () {
      final json = {
        'id': 'tx-tz-2',
        'title': 'Salary',
        'amount': 15000000.0,
        'type': 'income',
        'category': 'Income',
        'date': '2026-10-24T13:30:00Z', // UTC 13:30
      };

      final tx = Transaction.fromJson(json);
      expect(tx.date.isUtc, isFalse); // Has been converted to local
    });

    test('Transaction.toMap() and fromMap() round-trips via UTC', () {
      final tx = Transaction(
        id: 'tx-tz-3',
        title: 'Books',
        amount: 120000.0,
        type: TransactionType.expense,
        category: 'Education',
        date: DateTime(2026, 10, 24, 15, 0, 0),
      );

      final map = tx.toMap();
      expect((map['date'] as String).endsWith('Z'), isTrue);

      final reconstructed = Transaction.fromMap(map);
      expect(reconstructed.date.isUtc, isFalse);
      expect(reconstructed.date.hour, tx.date.hour);
      expect(reconstructed.date.minute, tx.date.minute);
    });

    test('SyncOutboxItem.toBackendOperation() converts transactionTime to UTC', () {
      final outboxItem = SyncOutboxItem(
        operationId: 'op-tz-1',
        userId: 'user-1',
        entityType: 'transaction',
        entityId: 'tx-tz-4',
        operationType: 'CREATE',
        payload: {
          'title': 'Dinner',
          'amount': 85000.0,
          'date': '2026-10-24T21:00:00.000', // Naive or local string
        },
        version: 1,
      );

      final op = outboxItem.toBackendOperation();
      final txTime = op['transactionTime'] as String;
      expect(txTime.endsWith('Z'), isTrue);
    });
  });
}
