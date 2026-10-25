import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/bill_splitter_screen.dart';
import 'package:peggy/presentation/widgets/qris_display_card.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  Widget buildTestableWidget(Widget child) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeProvider>.value(value: ThemeProvider()),
      ],
      child: MaterialApp(
        home: child,
      ),
    );
  }

  group('BillSplitterScreen Widget Tests', () {
    testWidgets('Renders Bill Splitter Screen with tabs and hero banner', (tester) async {
      await tester.pumpWidget(buildTestableWidget(const BillSplitterScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Bill Splitter & QRIS'), findsOneWidget);
      expect(find.text('Split Calculator'), findsOneWidget);
      expect(find.text('QRIS & Debts'), findsOneWidget);
      expect(find.text('Saved History'), findsOneWidget);

      // Hero banner with grand total and title
      expect(find.text('Grand Total Bill'), findsOneWidget);
      expect(find.text('Total Paid Upfront'), findsOneWidget);
    });

    testWidgets('Switches to QRIS & Debts tab and displays peer debts', (tester) async {
      await tester.pumpWidget(buildTestableWidget(const BillSplitterScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Tap on QRIS & Debts tab
      final debtsTab = find.text('QRIS & Debts');
      expect(debtsTab, findsOneWidget);
      await tester.tap(debtsTab);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Who Owes Whom (Minimized Peer Debts)'), findsOneWidget);
      expect(find.text('Individual Participant Receipts'), findsOneWidget);
    });

    testWidgets('QrisDisplayCard renders EMVCo banner, QR canvas, and action buttons', (tester) async {
      const qrisData = '00020101021226590013COM.PEGGY.PAY0115ID10200392019400203UMI5204581253033605409156600.005802ID5925SUSHI TEI PLAZA INDONESIA6007JAKARTA61051031062250110BILL-982140511PEGGY-SPLIT0705PEG016304E12F';

      await tester.pumpWidget(
        buildTestableWidget(
          const Scaffold(
            body: SingleChildScrollView(
              child: QrisDisplayCard(
                rawQris: qrisData,
                payeeName: 'Alex Dining Share',
                amount: 156600.0,
                nmid: 'ID1020039201940',
                acquirerCode: 'BCA',
                billNumber: 'BILL-98214',
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('QRIS'), findsOneWidget);
      expect(find.text('PEMBAYARAN DIGITAL'), findsOneWidget);
      expect(find.text('Alex Dining Share'), findsOneWidget);
      expect(find.text('NOMINAL PEMBAYARAN'), findsOneWidget);
      expect(find.text('Rp 156.600'), findsOneWidget);
      expect(find.text('Copy QR'), findsOneWidget);
      expect(find.text('WhatsApp'), findsOneWidget);
      expect(find.text('Bank App Handoff'), findsOneWidget);
      expect(find.text('Inspect TLV'), findsOneWidget);
    });
  });
}
