import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/tag_report_screen.dart';

class _ReportService extends Fake implements TransactionService {
  @override
  String get tagProfileId => 'guest_user';

  @override
  Future<List<Transaction>> getStoredTransactions() async => [
    Transaction(id: '1', title: 'Lunch', amount: 100,
      category: 'food', type: TransactionType.expense, date: DateTime(2026, 6, 15),
      description: '#old'),
  ];
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  testWidgets('report shows stored tags, monthly trends and management actions', (tester) async {
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: ThemeProvider(),
      child: MaterialApp(home: TagReportScreen(txService: _ReportService())),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All Time'));
    await tester.pumpAndSettle();
    expect(find.text('#old'), findsOneWidget);
    expect(find.text('Monthly spending trend'), findsOneWidget);
    await tester.tap(find.byTooltip('Manage #old'));
    await tester.pumpAndSettle();
    expect(find.text('Rename / merge'), findsOneWidget);
    expect(find.text('Delete tag'), findsOneWidget);
    expect(find.text('Monthly budget'), findsOneWidget);
  });
}
