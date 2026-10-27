import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/saved_search.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/transaction_search_filter.dart';
import 'package:peggy/domain/services/saved_search_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/presentation/screens/advanced_search_screen.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(
      envString:
          'API_BASE_URL=http://localhost:8080\nSUPABASE_URL=http://localhost:54321\nSUPABASE_ANON_KEY=mock-key',
    );
  });

  group('TransactionSearchFilter Unit Tests', () {
    final now = DateTime(2026, 6, 15, 12, 0);

    final txCoffee = Transaction(
      id: 'tx-1',
      title: 'Starbucks Coffee',
      amount: 45000.0,
      type: TransactionType.expense,
      category: 'food',
      date: now,
      pocketId: 1,
      description: 'Latte with team',
      status: 'completed',
    );

    final txSalary = Transaction(
      id: 'tx-2',
      title: 'Monthly Salary',
      amount: 15000000.0,
      type: TransactionType.income,
      category: 'salary',
      date: DateTime(2026, 6, 1, 9, 0),
      pocketId: 2,
      description: 'Payroll company transfer',
      status: 'completed',
    );

    final txVoided = Transaction(
      id: 'tx-3',
      title: 'Mistaken Indomaret',
      amount: 125000.0,
      type: TransactionType.expense,
      category: 'shopping',
      date: DateTime(2026, 6, 10, 14, 0),
      pocketId: 1,
      description: 'Double swipe error',
      correctionReason: 'Customer refund requested',
      status: 'voided',
      isDeleted: true,
    );

    final txPending = Transaction(
      id: 'tx-4',
      title: 'Gas Station Shell',
      amount: 300000.0,
      type: TransactionType.expense,
      category: 'transport',
      date: DateTime(2026, 5, 20, 17, 0),
      pocketId: 1,
      syncStatus: SyncStatus.pending,
      status: 'pending',
    );

    test('Filter by Merchant name matches title or institution', () {
      const filter1 = TransactionSearchFilter(merchant: 'starbucks');
      expect(filter1.matches(txCoffee), isTrue);
      expect(filter1.matches(txSalary), isFalse);

      const filter2 = TransactionSearchFilter(merchant: 'indomaret');
      expect(filter2.matches(txVoided), isTrue);
      expect(filter2.matches(txCoffee), isFalse);
    });

    test('Filter by Notes matches description or correctionReason', () {
      const filterDesc = TransactionSearchFilter(notes: 'team');
      expect(filterDesc.matches(txCoffee), isTrue);
      expect(filterDesc.matches(txSalary), isFalse);

      const filterReason = TransactionSearchFilter(notes: 'refund');
      expect(filterReason.matches(txVoided), isTrue);
      expect(filterReason.matches(txCoffee), isFalse);
    });

    test('Filter by Amount min, max, and range', () {
      const minFilter = TransactionSearchFilter(minAmount: 100000);
      expect(minFilter.matches(txCoffee), isFalse); // 45k < 100k
      expect(minFilter.matches(txVoided), isTrue); // 125k >= 100k
      expect(minFilter.matches(txSalary), isTrue); // 15M >= 100k

      const maxFilter = TransactionSearchFilter(maxAmount: 200000);
      expect(maxFilter.matches(txCoffee), isTrue);
      expect(maxFilter.matches(txVoided), isTrue);
      expect(maxFilter.matches(txSalary), isFalse);

      const rangeFilter = TransactionSearchFilter(
        minAmount: 50000,
        maxAmount: 500000,
      );
      expect(rangeFilter.matches(txCoffee), isFalse);
      expect(rangeFilter.matches(txVoided), isTrue);
      expect(rangeFilter.matches(txPending), isTrue);
      expect(rangeFilter.matches(txSalary), isFalse);
    });

    test('Filter by Date Range inclusively', () {
      final juneOnly = TransactionSearchFilter(
        startDate: DateTime(2026, 6, 1),
        endDate: DateTime(2026, 6, 30),
      );

      expect(juneOnly.matches(txCoffee), isTrue);
      expect(juneOnly.matches(txSalary), isTrue);
      expect(juneOnly.matches(txVoided), isTrue);
      expect(juneOnly.matches(txPending), isFalse); // May 20
    });

    test('Filter by Category single and multi-selection', () {
      final foodFilter = const TransactionSearchFilter(categories: {'food'});
      expect(foodFilter.matches(txCoffee), isTrue);
      expect(foodFilter.matches(txSalary), isFalse);

      final multiFilter = const TransactionSearchFilter(
        categories: {'food', 'transport'},
      );
      expect(multiFilter.matches(txCoffee), isTrue);
      expect(multiFilter.matches(txPending), isTrue);
      expect(multiFilter.matches(txSalary), isFalse);
    });

    test('Filter by Pocket ID', () {
      const pocket1 = TransactionSearchFilter(pocketId: 1);
      expect(pocket1.matches(txCoffee), isTrue);
      expect(pocket1.matches(txSalary), isFalse); // pocketId 2
    });

    test('Filter by Pocket Type (cash / bank / e-wallet)', () {
      final types = {
        1: PocketType.cash,
        2: PocketType.bank,
        3: PocketType.ewallet,
      };

      const cashOnly = TransactionSearchFilter(pocketType: PocketType.cash);
      expect(
        cashOnly.matches(txCoffee, pocketTypes: types),
        isTrue,
      ); // pocket 1
      expect(
        cashOnly.matches(txSalary, pocketTypes: types),
        isFalse,
      ); // pocket 2

      const bankOnly = TransactionSearchFilter(pocketType: PocketType.bank);
      expect(bankOnly.matches(txSalary, pocketTypes: types), isTrue);
      expect(bankOnly.matches(txCoffee, pocketTypes: types), isFalse);

      const ewalletOnly = TransactionSearchFilter(
        pocketType: PocketType.ewallet,
      );
      expect(ewalletOnly.matches(txCoffee, pocketTypes: types), isFalse);
      expect(ewalletOnly.matches(txSalary, pocketTypes: types), isFalse);

      // Unknown pocket map or null pocket never matches a specific type
      expect(cashOnly.matches(txCoffee), isFalse);
      final noPocket = Transaction(
        id: 'tx-np',
        title: 'No pocket',
        amount: 1000,
        type: TransactionType.expense,
        category: 'food',
        date: now,
      );
      expect(cashOnly.matches(noPocket, pocketTypes: types), isFalse);

      // "All" (null) matches everything and is not an active filter
      const all = TransactionSearchFilter();
      expect(all.matches(txCoffee), isTrue);
      expect(all.isActive, isFalse);
      expect(cashOnly.isActive, isTrue);
      expect(cashOnly.activeFilterCount, 1);

      expect(cashOnly.copyWith(clearPocketType: true).pocketType, isNull);
      expect(
        TransactionSearchFilter.fromJson(bankOnly.toJson()).pocketType,
        PocketType.bank,
      );
    });

    test('Filter by Transaction Type', () {
      const incomeFilter = TransactionSearchFilter(
        type: TransactionType.income,
      );
      expect(incomeFilter.matches(txSalary), isTrue);
      expect(incomeFilter.matches(txCoffee), isFalse);

      const expenseFilter = TransactionSearchFilter(
        type: TransactionType.expense,
      );
      expect(expenseFilter.matches(txCoffee), isTrue);
      expect(expenseFilter.matches(txSalary), isFalse);
    });

    test('Filter by Status (completed, voided, pending)', () {
      const voidedFilter = TransactionSearchFilter(status: 'voided');
      expect(voidedFilter.matches(txVoided), isTrue);
      expect(voidedFilter.matches(txCoffee), isFalse);

      const completedFilter = TransactionSearchFilter(status: 'completed');
      expect(completedFilter.matches(txCoffee), isTrue);
      expect(completedFilter.matches(txVoided), isFalse);

      const pendingFilter = TransactionSearchFilter(status: 'pending');
      expect(pendingFilter.matches(txPending), isTrue);
      expect(pendingFilter.matches(txCoffee), isFalse);
    });

    test(
      'Combined Multi-Criteria Filter applies all dimensions simultaneously',
      () {
        final combined = TransactionSearchFilter(
          merchant: 'starbucks',
          notes: 'latte',
          type: TransactionType.expense,
          status: 'completed',
          pocketId: 1,
          categories: {'food'},
          minAmount: 30000,
          maxAmount: 60000,
          startDate: DateTime(2026, 6, 1),
          endDate: DateTime(2026, 6, 30),
        );

        // Matches all 8 dimensions
        expect(combined.matches(txCoffee), isTrue);

        // Fails on type / merchant
        expect(combined.matches(txSalary), isFalse);

        // Fails on status
        expect(combined.matches(txVoided), isFalse);

        // Active count should be 8 (merchant, notes, amount range, date range, categories, pocket, type, status)
        expect(combined.activeFilterCount, 8);
        expect(combined.isActive, isTrue);
      },
    );

    test('JSON serialization & deserialization round-trip', () {
      final original = TransactionSearchFilter(
        query: 'quick audit',
        merchant: 'Warung',
        notes: 'Lunch',
        minAmount: 20000.0,
        maxAmount: 80000.0,
        startDate: DateTime(2026, 4, 1),
        endDate: DateTime(2026, 4, 30),
        categories: {'food', 'transport'},
        pocketId: 3,
        type: TransactionType.expense,
        status: 'completed',
        sortBy: SearchSortOption.amountDesc,
      );

      final json = original.toJson();
      final reconstructed = TransactionSearchFilter.fromJson(json);

      expect(reconstructed.query, original.query);
      expect(reconstructed.merchant, original.merchant);
      expect(reconstructed.notes, original.notes);
      expect(reconstructed.minAmount, original.minAmount);
      expect(reconstructed.maxAmount, original.maxAmount);
      expect(reconstructed.startDate?.year, original.startDate?.year);
      expect(reconstructed.categories, original.categories);
      expect(reconstructed.pocketId, original.pocketId);
      expect(reconstructed.type, original.type);
      expect(reconstructed.status, original.status);
      expect(reconstructed.sortBy, SearchSortOption.amountDesc);
    });
  });

  group('SavedSearchService Tests', () {
    late SavedSearchService service;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      service = SavedSearchService();
    });

    test('getSavedSearches returns smart presets by default', () async {
      final searches = await service.getSavedSearches();
      expect(searches.isNotEmpty, isTrue);
      expect(
        searches.any((s) => s.id == 'preset_reconciliation_voided'),
        isTrue,
      );
      expect(searches.any((s) => s.id == 'preset_high_value_expenses'), isTrue);
      expect(searches.any((s) => s.id == 'preset_pending_sync'), isTrue);
      expect(searches.any((s) => s.id == 'preset_month_expenses'), isTrue);
    });

    test('saveSearch persists user search and combines with presets', () async {
      const customFilter = TransactionSearchFilter(
        merchant: 'Kopi Kenangan',
        type: TransactionType.expense,
      );

      final saved = await service.saveSearch(
        name: 'Daily Coffee Run',
        filter: customFilter,
      );

      expect(saved.id, isNotEmpty);
      expect(saved.name, 'Daily Coffee Run');
      expect(saved.isPreset, isFalse);

      final allSearches = await service.getSavedSearches();
      expect(allSearches.any((s) => s.id == saved.id), isTrue);

      // Mark used bumps usage
      await service.markUsed(saved.id);
      final updatedList = await service.getSavedSearches();
      final updated = updatedList.firstWhere((s) => s.id == saved.id);
      expect(updated.useCount, 2);

      // Delete custom search
      await service.deleteSearch(saved.id);
      final afterDelete = await service.getSavedSearches();
      expect(afterDelete.any((s) => s.id == saved.id), isFalse);
    });
  });

  group('TransactionService Search Integration', () {
    late TransactionService txService;

    setUp(() {
      txService = TransactionService();
      txService.clearAll();

      txService.addCachedTransactionForTesting(
        Transaction(
          id: 'tx-1',
          title: 'Starbucks Senayan',
          amount: 65000.0,
          type: TransactionType.expense,
          category: 'food',
          date: DateTime(2026, 6, 12),
          pocketId: 10,
          description: 'Iced Americano',
          status: 'completed',
        ),
      );

      txService.addCachedTransactionForTesting(
        Transaction(
          id: 'tx-2',
          title: 'Freelance Project Income',
          amount: 4500000.0,
          type: TransactionType.income,
          category: 'salary',
          date: DateTime(2026, 6, 14),
          pocketId: 20,
          description: 'Client payment',
          status: 'completed',
        ),
      );

      txService.addCachedTransactionForTesting(
        Transaction(
          id: 'tx-3',
          title: 'Erroneous Charge',
          amount: 250000.0,
          type: TransactionType.expense,
          category: 'other',
          date: DateTime(2026, 6, 8),
          pocketId: 10,
          status: 'voided',
          isDeleted: true,
        ),
      );
    });

    test('searchTransactions correctly filters and sorts', () {
      // General active search
      final allActive = txService.searchTransactions(
        const TransactionSearchFilter(),
      );
      expect(allActive.length, 2); // Excludes voided by default

      // Explicit status search for reconciliation
      final voidedOnly = txService.searchTransactions(
        const TransactionSearchFilter(status: 'voided'),
      );
      expect(voidedOnly.length, 1);
      expect(voidedOnly.first.id, 'tx-3');

      // Filter by merchant
      final starbucks = txService.searchTransactions(
        const TransactionSearchFilter(merchant: 'starbucks'),
      );
      expect(starbucks.length, 1);
      expect(starbucks.first.id, 'tx-1');

      // Sorting amountDesc
      final sortedAmount = txService.searchTransactions(
        const TransactionSearchFilter(sortBy: SearchSortOption.amountDesc),
      );
      expect(sortedAmount.first.amount, 4500000.0);
      expect(sortedAmount.last.amount, 65000.0);
    });

    test('getSearchSummary calculates correct financial totals', () {
      final all = txService.searchTransactions(const TransactionSearchFilter());
      final summary = txService.getSearchSummary(all);

      expect(summary.totalCount, 2);
      expect(summary.totalIncome, 4500000.0);
      expect(summary.totalExpense, 65000.0);
      expect(summary.netBalance, 4435000.0);
    });
  });

  group('AdvancedSearchScreen Widget Tests', () {
    testWidgets(
      'AdvancedSearchScreen renders search bar, filters, and results',
      (tester) async {
        final txService = TransactionService();
        txService.clearAll();

        txService.addCachedTransactionForTesting(
          Transaction(
            id: 'test-1',
            title: 'Bakmi GM',
            amount: 52000.0,
            type: TransactionType.expense,
            category: 'food',
            date: DateTime(2026, 7, 1),
            status: 'completed',
          ),
        );

        txService.addCachedTransactionForTesting(
          Transaction(
            id: 'test-2',
            title: 'Consulting Fee',
            amount: 2000000.0,
            type: TransactionType.income,
            category: 'salary',
            date: DateTime(2026, 7, 2),
            status: 'completed',
          ),
        );

        final themeProvider = ThemeProvider();

        await tester.pumpWidget(
          ChangeNotifierProvider<ThemeProvider>.value(
            value: themeProvider,
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('en'),
              home: AdvancedSearchScreen(
                txService: txService,
                autoInitializeServices: false,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Verify search input field exists
        expect(
          find.byKey(const ValueKey('search_input_field')),
          findsOneWidget,
        );

        // Verify filter button exists
        expect(
          find.byKey(const ValueKey('open_filter_button')),
          findsOneWidget,
        );

        // Verify initial transactions are displayed
        expect(find.text('Bakmi GM'), findsOneWidget);
        expect(find.text('Consulting Fee'), findsOneWidget);
        expect(find.text('2 results'), findsOneWidget);

        // Type query to filter
        await tester.enterText(
          find.byKey(const ValueKey('search_input_field')),
          'Bakmi',
        );
        await tester.pumpAndSettle();

        // Bakmi GM should remain, Consulting Fee should be hidden
        expect(find.text('Bakmi GM'), findsOneWidget);
        expect(find.text('Consulting Fee'), findsNothing);
        expect(find.text('1 results'), findsOneWidget);

        // Tap Quick Preset 'Income'
        await tester.tap(find.text('Income'));
        await tester.pumpAndSettle();

        // Clear search query
        await tester.enterText(
          find.byKey(const ValueKey('search_input_field')),
          '',
        );
        await tester.pumpAndSettle();

        // Income preset shows Consulting Fee
        expect(find.text('Consulting Fee'), findsOneWidget);
        expect(find.text('Bakmi GM'), findsNothing);
        expect(find.text('1 active filter'), findsOneWidget);

        // Reset directly from the active-filter banner.
        if (find
            .byKey(const ValueKey('reset_all_active_filters_button'))
            .evaluate()
            .isNotEmpty) {
          await tester.tap(
            find.byKey(const ValueKey('reset_all_active_filters_button')),
          );
          await tester.pumpAndSettle();
          expect(find.text('Bakmi GM'), findsOneWidget);
          expect(find.text('Consulting Fee'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('active_filters_banner')),
            findsNothing,
          );
          expect(find.text('Filters reset'), findsOneWidget);
          expect(
            tester.widget<SnackBar>(find.byType(SnackBar)).duration,
            const Duration(seconds: 5),
          );

          await tester.tap(find.text('Undo'));
          await tester.pumpAndSettle();
          expect(find.text('Consulting Fee'), findsOneWidget);
          expect(find.text('Bakmi GM'), findsNothing);

          await tester.tap(find.byKey(const ValueKey('open_filter_button')));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Reset All'));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('filter_apply_button')));
          await tester.pumpAndSettle();

          expect(find.text('Bakmi GM'), findsOneWidget);
          expect(find.text('Consulting Fee'), findsOneWidget);
          expect(find.text('Filters reset'), findsOneWidget);

          await tester.tap(find.text('Undo'));
          await tester.pumpAndSettle();
          expect(find.text('Consulting Fee'), findsOneWidget);
          expect(find.text('Bakmi GM'), findsNothing);
        }
      },
    );
  });
}
