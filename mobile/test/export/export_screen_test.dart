import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/export_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/presentation/screens/export_data_screen.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

void main() {
  group('ExportDataScreen Widget Tests', () {
    late TransactionService txService;
    late ExportService exportService;

    setUpAll(() {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    });

    setUp(() {
      txService = TransactionService();
      txService.addCachedTransactionForTesting(
        Transaction(
          id: 'tx-1',
          title: 'Consulting Income',
          amount: 5000000,
          type: TransactionType.income,
          category: 'Income',
          date: DateTime.now(),
        ),
      );
      txService.addCachedTransactionForTesting(
        Transaction(
          id: 'tx-2',
          title: 'Internet Fiber Optic',
          amount: 450000,
          type: TransactionType.expense,
          category: 'Utilities',
          date: DateTime.now(),
          attachmentUrl: 'receipt.jpg',
        ),
      );

      exportService = ExportService(transactionService: txService);
    });

    Widget createTestApp() {
      return MultiProvider(
        providers: [
          Provider<TransactionService>.value(value: txService),
        ],
        child: MaterialApp(
          home: ExportDataScreen(exportService: exportService),
        ),
      );
    }

    testWidgets('ExportDataScreen renders tabs, format cards, and financial summary', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      // Check AppBar title
      expect(find.text('Data Export & Statements'), findsOneWidget);

      // Check 3 tabs
      expect(find.text('Export Hub'), findsOneWidget);
      expect(find.text('CSV Raw Data'), findsOneWidget);

      // Check format cards & tabs
      expect(find.text('PDF Statement'), findsNWidgets(2)); // tab + card
      expect(find.text('Excel (.xlsx)'), findsOneWidget);
      expect(find.text('CSV Data'), findsOneWidget);
      expect(find.text('JSON Data'), findsOneWidget);

      // Check period chips
      expect(find.text('This Month'), findsOneWidget);
      expect(find.text('Last Month'), findsOneWidget);
      expect(find.text('Last 3 Months'), findsOneWidget);
      expect(find.text('All Time'), findsOneWidget);

      // Check KPI labels
      expect(find.text('Total Inflow'), findsOneWidget);
      expect(find.text('Total Outflow'), findsOneWidget);
      expect(find.text('Net Cashflow'), findsOneWidget);
      expect(find.text('Savings Rate'), findsOneWidget);

      expect(find.text('EXPORT COVERAGE'), findsOneWidget);
      expect(find.text('Transactions'), findsOneWidget);
      expect(find.text('1 receipt of 2 transactions'), findsOneWidget);
      expect(find.text('Covered pockets (1)'), findsOneWidget);
      expect(find.text('Main Wallet'), findsOneWidget);

      // Check export buttons
      expect(find.text('Copy CSV Data to Clipboard'), findsOneWidget);
    });

    testWidgets('Switching tabs to PDF Statement displays bank e-statement preview', (tester) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      // Tap on Tab 1 (PDF Statement)
      await tester.tap(find.byType(Tab).at(1));
      await tester.pumpAndSettle();

      expect(find.text('PEGGY FINANCIAL'), findsOneWidget);
      expect(find.text('e-Statement'), findsOneWidget);
      expect(find.text('Cryptographically Certified'), findsOneWidget);
      expect(find.text('Itemized Ledger (2 Records)'), findsOneWidget);
    });

    testWidgets('JSON export can be selected after reviewing coverage', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('JSON Data'));
      await tester.pumpAndSettle();
      expect(find.text('EXPORT COVERAGE'), findsOneWidget);
      expect(find.text('Generate & Export JSON Data'), findsOneWidget);

      await tester.tap(find.text('Generate & Export JSON Data'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(find.text('JSON Data Ready'), findsOneWidget);
      expect(find.text('Records: 2 transactions'), findsOneWidget);
    });

    testWidgets('Switching tabs to CSV Raw Data displays text view', (tester) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      // Tap on Tab 2 (CSV Raw Data)
      await tester.tap(find.byType(Tab).at(2));
      await tester.pumpAndSettle();

      expect(find.text('2 Transactions formatted as CSV'), findsOneWidget);
      expect(find.text('Copy to Clipboard'), findsOneWidget);
    });
  });
}
