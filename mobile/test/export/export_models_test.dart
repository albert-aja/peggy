import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/export_models.dart';

void main() {
  group('Export Models Tests', () {
    test('ExportFormat extension properties', () {
      expect(ExportFormat.csv.displayName, 'CSV Spreadsheet');
      expect(ExportFormat.csv.extensionName, 'csv');
      expect(ExportFormat.csv.mimeType, 'text/csv');

      expect(ExportFormat.pdf.displayName, 'PDF Bank Statement');
      expect(ExportFormat.pdf.extensionName, 'pdf');
      expect(ExportFormat.pdf.mimeType, 'application/pdf');

      expect(ExportFormat.excel.displayName, 'Excel Workbook (.xlsx)');
      expect(ExportFormat.excel.extensionName, 'xlsx');
      expect(ExportFormat.excel.mimeType, 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
    });

    test('StatementFilter copyWith', () {
      final initial = StatementFilter(
        month: DateTime(2026, 10),
        pocketId: 1,
        type: 'expense',
      );

      final modified = initial.copyWith(pocketId: 2, type: 'all');
      expect(modified.pocketId, 2);
      expect(modified.type, 'all');
      expect(modified.month, DateTime(2026, 10));
    });

    test('StatementSummary JSON serialization and deserialization', () {
      final summary = StatementSummary(
        statementId: 'STMT-2026-10-TEST',
        period: 'OCTOBER 2026',
        generatedAt: DateTime(2026, 10, 23, 10, 0),
        openingBalance: 2000000,
        totalIncome: 10000000,
        totalExpense: 4000000,
        netSavings: 6000000,
        savingsRate: 60.0,
        closingBalance: 8000000,
        transactionCount: 15,
        incomeCount: 2,
        expenseCount: 13,
        categoryBreakdown: {'Food': 1500000, 'Bills': 2500000},
        pocketBreakdown: {'Main': 8000000},
      );

      final json = summary.toJson();
      expect(json['statementId'], 'STMT-2026-10-TEST');
      expect(json['totalIncome'], 10000000);
      expect(json['totalExpense'], 4000000);
      expect(json['categoryBreakdown']['Food'], 1500000);

      final reconstructed = StatementSummary.fromJson(json);
      expect(reconstructed.statementId, summary.statementId);
      expect(reconstructed.netSavings, 6000000);
      expect(reconstructed.categoryBreakdown['Bills'], 2500000);
      expect(reconstructed.pocketBreakdown['Main'], 8000000);
    });

    test('ExportResult byte length getter', () {
      final bytes = Uint8List.fromList([1, 2, 3, 4, 5]);
      final res = ExportResult(
        format: ExportFormat.pdf,
        fileName: 'test.pdf',
        bytes: bytes,
        recordCount: 5,
        generatedAt: DateTime.now(),
      );
      expect(res.byteLength, 5);
    });
  });
}
