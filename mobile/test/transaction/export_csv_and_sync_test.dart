import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:peggy/data/models/recurring_transaction.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/receipt_ocr_service.dart';
import 'package:peggy/domain/services/scheduler_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() {
  late TransactionService txService;

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(envString: 'API_BASE_URL=http://localhost:8080\nSUPABASE_URL=http://localhost:54321\nSUPABASE_ANON_KEY=mock-key');
  });

  group('TransactionService CSV Export Tests', () {
    setUp(() {
      txService = TransactionService();
      txService.clearAll();
    });

    test('exportToCsv generates correct headers when empty', () {
      final csv = txService.exportToCsv();
      expect(csv.trim(), 'ID,Date,Title,Type,Category,Amount,Status,Institution,CorrectionReason,Description');
    });

    test('exportToCsv formats transaction rows properly and escapes quotes', () {
      final now = DateTime(2026, 5, 10);
      final tx1 = Transaction(
        id: 'tx-1',
        title: 'Lunch with "Friends"',
        amount: 45000.0,
        type: TransactionType.expense,
        category: 'Food & Dining',
        date: now,
        institution: 'BCA Bank',
        description: 'Warung "Sedap"',
      );
      final tx2 = Transaction(
        id: 'tx-2',
        title: 'Salary Deposit',
        amount: 5000000.0,
        type: TransactionType.income,
        category: 'Salary',
        date: DateTime(2026, 4, 25),
        institution: 'Mandiri',
      );

      txService.addCachedTransactionForTesting(tx1);
      txService.addCachedTransactionForTesting(tx2);

      // All transactions
      final allCsv = txService.exportToCsv();
      expect(allCsv.contains('ID,Date,Title,Type,Category,Amount,Status,Institution,CorrectionReason,Description'), isTrue);
      expect(allCsv.contains('tx-1,2026-05-10,"Lunch with ""Friends""",expense,"Food & Dining",45000.00,completed,"BCA Bank","","Warung ""Sedap"""'), isTrue);
      expect(allCsv.contains('tx-2,2026-04-25,"Salary Deposit",income,"Salary",5000000.00,completed,"Mandiri","",""'), isTrue);

      // Filtered by month (May 2026)
      final mayCsv = txService.exportToCsv(month: DateTime(2026, 5, 1));
      expect(mayCsv.contains('tx-1'), isTrue);
      expect(mayCsv.contains('tx-2'), isFalse);
    });
  });

  group('ReceiptOcrService & SchedulerService Remote Sync Fallback Tests', () {
    test('ReceiptOcrService parseReceiptImage falls back safely when offline', () async {
      final ocrService = ReceiptOcrService();
      final result = await ocrService.parseReceiptImage([0, 1, 2, 3]);
      expect(result, isNotNull);
      expect(result.rawText, isEmpty);
    });

    test('SchedulerService syncWithRemote handles rules gracefully offline', () async {
      final scheduler = SchedulerService();
      scheduler.clearRulesForTesting();
      scheduler.addRuleForTesting(
        RecurringTransaction(
          id: 'rule-test-1',
          title: 'Monthly Spotify',
          amount: 54990,
          type: 'expense',
          category: 'Entertainment',
          frequency: RecurringFrequency.monthly,
          startDate: DateTime(2026, 1, 1),
          nextExecutionDate: DateTime(2026, 1, 1),
        ),
      );

      // Should complete without throwing an unhandled exception
      await scheduler.syncWithRemote();
      expect(scheduler.rules.length, 1);
    });
  });
}
