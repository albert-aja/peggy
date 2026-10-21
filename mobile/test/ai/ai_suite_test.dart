import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:peggy/domain/services/ai/ai_models.dart';
import 'package:peggy/domain/services/ai/gemini_ai_service.dart';
import 'package:peggy/presentation/screens/ai_chat_screen.dart';
import 'package:peggy/presentation/widgets/ai_diagnostics_card.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(
      envString: 'SUPABASE_URL=https://placeholder.supabase.co\nSUPABASE_ANON_KEY=placeholder-anon-key-placeholder-anon-key\nAPI_BASE_URL=http://localhost:8080\n',
    );
    try {
      await Supabase.initialize(
        url: 'https://placeholder.supabase.co',
        anonKey: 'placeholder-anon-key-placeholder-anon-key',
      );
    } catch (_) {}
  });

  group('GeminiAiService Unit Tests', () {
    final aiService = GeminiAiService();

    test('Natural Language Expense Parser extracts title, amount, category and pocket', () {
      final draft1 = aiService.parseNaturalLanguageExpense('45k lunch at McD with BCA');
      expect(draft1, isNotNull);
      expect(draft1!.amount, equals(45000.0));
      expect(draft1.title, isNotEmpty);
      expect(draft1.pocketName, equals('BCA'));

      final draft2 = aiService.parseNaturalLanguageExpense('Rp 125.000 groceries at Superindo');
      expect(draft2, isNotNull);
      expect(draft2!.amount, equals(125000.0));
      expect(draft2.title, contains('Superindo'));

      final draft3 = aiService.parseNaturalLanguageExpense('coffee 35rb');
      expect(draft3, isNotNull);
      expect(draft3!.amount, equals(35000.0));
    });

    test('Local Spending Diagnostics accurately identifies savings rate and health status', () async {
      final healthyContext = FinancialContext(
        totalIncome: 10000000,
        totalExpense: 6000000,
        netSavings: 4000000,
        currencySymbol: 'Rp',
        categorySpending: {'Food': 2500000, 'Rent': 2000000, 'Transport': 1500000},
        pocketBalances: ['BCA: Rp 15,000,000', 'GoPay: Rp 500,000'],
        recentTransactions: ['Lunch: Rp 50,000 (Food)'],
        month: DateTime(2026, 10),
      );

      final diag = await aiService.generateDiagnostics(healthyContext);
      expect(diag.healthScoreLabel, isNotEmpty);
      expect(diag.summary, isNotEmpty);
      expect(diag.positiveHighlights, isNotEmpty);
      expect(diag.actionableAdvice, isNotEmpty);
    });

    test('Chat Copilot handles intent analysis for spending queries and purchase affordability', () async {
      final context = FinancialContext(
        totalIncome: 10000000,
        totalExpense: 5000000,
        netSavings: 5000000,
        currencySymbol: 'Rp',
        categorySpending: {'Food': 3000000, 'Bills': 2000000},
        pocketBalances: ['BCA: Rp 10,000,000'],
        recentTransactions: ['Groceries: Rp 200,000 (Food)'],
        month: DateTime(2026, 10),
      );

      final spendingMsg = await aiService.sendChatMessage(
        userMessage: 'Show me my monthly spending summary',
        conversationHistory: [],
        context: context,
      );
      expect(spendingMsg.text, contains('Monthly Spending Summary'));
      expect(spendingMsg.text, contains('5,000,000'));

      final affordMsg = await aiService.sendChatMessage(
        userMessage: 'Can I afford a Rp 500.000 dinner?',
        conversationHistory: [],
        context: context,
      );
      expect(affordMsg.text, contains('afford this'));

      final logMsg = await aiService.sendChatMessage(
        userMessage: 'Spent 50k for coffee using GoPay',
        conversationHistory: [],
        context: context,
      );
      expect(logMsg.actionDraft, isNotNull);
      expect(logMsg.actionDraft!.amount, equals(50000.0));
    });
  });

  group('AI Widgets UI Tests', () {
    testWidgets('AiDiagnosticsCard mounts and displays diagnostics content', (tester) async {
      final context = FinancialContext(
        totalIncome: 8000000,
        totalExpense: 4000000,
        netSavings: 4000000,
        currencySymbol: 'Rp',
        categorySpending: {'Food': 2000000, 'Utilities': 2000000},
        pocketBalances: ['BCA: Rp 5,000,000'],
        recentTransactions: ['Coffee: Rp 35,000 (Food)'],
        month: DateTime(2026, 10),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AiDiagnosticsCard(financialContext: context),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('AI Spending Diagnostic'), findsOneWidget);
      expect(find.byIcon(Icons.auto_awesome), findsOneWidget);
    });

    testWidgets('AiChatScreen mounts, displays welcome message and quick prompt chips', (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(),
          child: const MaterialApp(
            home: AiChatScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Peggy Copilot'), findsWidgets);
      expect(find.text('📊 Spending summary this month'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.byIcon(Icons.send), findsOneWidget);
    });
  });
}
