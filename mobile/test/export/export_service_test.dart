import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/export_models.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/export_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

void main() {
  group('ExportService Tests', () {
    late TransactionService txService;
    late ExportService exportService;

    setUpAll(() {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    });

    setUp(() {
      txService = TransactionService();

      // Seed cached transactions for deterministic unit testing
      txService.addCachedTransactionForTesting(
        Transaction(
          id: 'tx-1',
          title: 'Monthly Salary',
          amount: 12000000,
          type: TransactionType.income,
          category: 'Income',
          date: DateTime(2026, 10, 1, 9, 0),
          pocketId: 1,
          institution: 'BCA',
        ),
      );

      txService.addCachedTransactionForTesting(
        Transaction(
          id: 'tx-2',
          title: 'Groceries, Fruits & Vegetables',
          amount: 650000,
          type: TransactionType.expense,
          category: 'Groceries',
          date: DateTime(2026, 10, 5, 14, 0),
          pocketId: 1,
          institution: 'BCA',
        ),
      );

      txService.addCachedTransactionForTesting(
        Transaction(
          id: 'tx-3',
          title: 'Coffee & Snacks',
          amount: 45000,
          type: TransactionType.expense,
          category: 'Dining',
          date: DateTime(2026, 10, 10, 10, 30),
          pocketId: 2,
          institution: 'GoPay',
        ),
      );

      exportService = ExportService(transactionService: txService);
    });

    test('calculateSummary returns correct totals, counts and percentages', () {
      final summary = exportService.calculateSummary(
        filter: StatementFilter(month: DateTime(2026, 10)),
      );

      expect(summary.period, 'OCTOBER 2026');
      expect(summary.totalIncome, 12000000);
      expect(summary.totalExpense, 695000);
      expect(summary.netSavings, 11305000);
      expect(summary.transactionCount, 3);
      expect(summary.incomeCount, 1);
      expect(summary.expenseCount, 2);
      expect(summary.categoryBreakdown['Groceries'], 650000);
      expect(summary.categoryBreakdown['Dining'], 45000);
    });

    test('generateCsvExport generates compliant CSV with UTF-8 BOM and escaped fields', () {
      final res = exportService.generateCsvExport(
        filter: StatementFilter(month: DateTime(2026, 10)),
      );

      expect(res.format, ExportFormat.csv);
      expect(res.recordCount, 3);
      expect(res.textContent, isNotNull);

      final text = res.textContent!;
      expect(text.startsWith('\uFEFF'), isTrue, reason: 'Must have UTF-8 BOM for Excel compatibility');
      expect(text.contains('ID,Date,Time,Title,Type,Category,Amount,Status,PocketID,Institution,Notes'), isTrue);
      expect(text.contains('"Groceries, Fruits & Vegetables"'), isTrue, reason: 'Must escape commas in title');
      expect(text.contains('12000000.00'), isTrue);
    });

    test('generateJsonExport includes filtered transaction data', () {
      final result = exportService.generateJsonExport(
        filter: StatementFilter(month: DateTime(2026, 10)),
      );

      expect(result.format, ExportFormat.json);
      expect(result.recordCount, 3);
      expect(result.fileName.endsWith('.json'), isTrue);
      expect(jsonDecode(result.textContent!) as List, hasLength(3));
      expect(result.textContent, contains('Monthly Salary'));
    });

    test('generatePdfStatement generates valid PDF 1.4 document binary', () {
      final res = exportService.generatePdfStatement(
        filter: StatementFilter(month: DateTime(2026, 10)),
      );

      expect(res.format, ExportFormat.pdf);
      expect(res.recordCount, 3);
      expect(res.bytes.length, greaterThan(500));

      final pdfStr = latin1.decode(res.bytes);
      expect(pdfStr.startsWith('%PDF-1.4'), isTrue);
      expect(pdfStr.contains('PEGGY PERSONAL FINANCE'), isTrue);
      expect(pdfStr.contains('CERTIFIED PEGGY SYSTEM AUDIT STATEMENT'), isTrue);
      expect(pdfStr.contains('xref'), isTrue);
      expect(pdfStr.contains('trailer'), isTrue);
      expect(pdfStr.contains('%%EOF'), isTrue);
    });

    test('generateExcelWorkbook produces genuine OpenXML multi-sheet workbook (.xlsx)', () {
      final res = exportService.generateExcelWorkbook(
        filter: StatementFilter(month: DateTime(2026, 10)),
      );

      expect(res.format, ExportFormat.excel);
      expect(res.recordCount, 3);
      expect(res.bytes.length, greaterThan(500));

      // Decode ZIP archive using archive library
      final zipDecoder = ZipDecoder();
      final archive = zipDecoder.decodeBytes(res.bytes);

      final entryNames = archive.map((f) => f.name).toSet();
      expect(entryNames.contains('[Content_Types].xml'), isTrue);
      expect(entryNames.contains('_rels/.rels'), isTrue);
      expect(entryNames.contains('xl/workbook.xml'), isTrue);
      expect(entryNames.contains('xl/worksheets/sheet1.xml'), isTrue, reason: 'Sheet 1: Executive Summary');
      expect(entryNames.contains('xl/worksheets/sheet2.xml'), isTrue, reason: 'Sheet 2: Transaction Ledger');
      expect(entryNames.contains('xl/worksheets/sheet3.xml'), isTrue, reason: 'Sheet 3: Category Breakdown');
      expect(entryNames.contains('xl/worksheets/sheet4.xml'), isTrue, reason: 'Sheet 4: Pocket Balances');
      expect(entryNames.contains('xl/styles.xml'), isTrue);
    });

    test('getFilteredTransactions applies pocket and type filters', () {
      final pocket1List = exportService.getFilteredTransactions(
        filter: StatementFilter(pocketId: 1),
      );
      expect(pocket1List.length, 2);

      final incomeOnly = exportService.getFilteredTransactions(
        filter: StatementFilter(type: 'income'),
      );
      expect(incomeOnly.length, 1);
      expect(incomeOnly.first.title, 'Monthly Salary');
    });
  });
}
