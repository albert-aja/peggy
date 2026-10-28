import 'dart:convert';
import 'package:dio/dio.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/domain/services/merchant_category_memory.dart';
import 'package:peggy/domain/services/entry_preference_memory.dart';
import 'package:peggy/domain/services/personalization_metrics.dart';
import 'package:peggy/data/datasources/local/local_transaction_repository.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/core/network/api_client.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/add_transaction_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

void main() {
  Future<void> settleMemory(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
    }
    await tester.pumpAndSettle();
  }

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          channel,
          (MethodCall methodCall) async => null,
        );
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await AppDatabase().initInMemory();
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(
      envString:
          'API_BASE_URL=\nSUPABASE_URL=https://placeholder.supabase.co\nSUPABASE_ANON_KEY=placeholder\n',
    );
  });

  tearDownAll(() async {
    TransactionService().clearAll();
    await AppDatabase().close();
  });

  setUp(() async => AppDatabase().initInMemory());

  testWidgets(
    'Tier 1 values require taps; notes confirm replacement; controls stop recall',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final service = TransactionService()..clearAll();
      final memory = EntryPreferenceMemory();
      await tester.runAsync(() async {
        for (var i = 0; i < 3; i++) {
          final tx = Transaction(
            id: 'entry-$i',
            userId: 'guest_user',
            title: 'Indomaret',
            amount: 25000,
            category: 'shopping',
            type: TransactionType.expense,
            description: 'Weekly groceries #home',
            date: DateTime.now(),
          );
          await LocalTransactionRepository().saveServerTransactions([tx]);
          service.addCachedTransactionForTesting(tx);
          await memory.recordSaved(
            savedTransaction: tx,
            currency: 'IDR',
            explicitFields: {
              EntryField.amount,
              EntryField.note,
              EntryField.tag,
            },
          );
        }
      });
      await tester.pumpWidget(
        ChangeNotifierProvider<ThemeProvider>.value(
          value: ThemeProvider(),
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AddTransactionScreen(
              initialTitle: 'Indomaret',
              initialAmount: 10000,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 3)),
      );
      await settleMemory(tester);
      final amountField = find.byKey(
        const ValueKey('transaction_amount_field'),
      );
      final noteField = find.byKey(const ValueKey('transaction_note_field'));
      expect(tester.widget<TextField>(amountField).controller!.text, '10000');
      expect(tester.widget<TextField>(noteField).controller!.text, '');
      final amount = find.byKey(
        const ValueKey('entry_suggestion_amount_25000.0'),
      );
      await tester.ensureVisible(amount);
      await tester.tap(amount);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(amountField).controller!.text, '25000.0');
      final tag = find.byKey(const ValueKey('entry_suggestion_tag_home'));
      await tester.ensureVisible(tag);
      await tester.tap(tag);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(noteField).controller!.text, '#home');
      final note = find.byKey(
        const ValueKey('entry_suggestion_note_Weekly groceries #home'),
      );
      await tester.ensureVisible(note);
      await tester.tap(note);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Cancel').last);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(noteField).controller!.text, '#home');
      await tester.tap(note);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Use note'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(noteField).controller!.text,
        'Weekly groceries #home',
      );
      final inspect = find.byKey(const ValueKey('inspect_entry_memory'));
      await tester.ensureVisible(inspect);
      await tester.tap(inspect);
      await settleMemory(tester);
      expect(find.text('Local entry memory'), findsOneWidget);
      expect(find.text('indomaret'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Close'));
      await tester.pumpAndSettle();
      final enabled = find.byKey(const ValueKey('entry_learning_enabled'));
      await tester.ensureVisible(enabled);
      await tester.tap(enabled);
      await settleMemory(tester);
      expect(await tester.runAsync(() => memory.isEnabled()), isFalse);
      expect(find.text('On-device suggestions · tap to apply'), findsNothing);
      final outbox = await tester.runAsync(
        () async => (await AppDatabase().database).query('sync_outbox'),
      );
      expect(
        outbox,
        isEmpty,
        reason: 'Suggestion taps never save financial operations',
      );
    },
  );

  testWidgets(
    'open form clears personalization when signed-in account changes',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await Supabase.initialize(
        url: 'https://placeholder.supabase.co',
        publishableKey: 'placeholder',
        authOptions: const FlutterAuthClientOptions(
          autoRefreshToken: false,
          detectSessionInUri: false,
        ),
      );
      addTearDown(() => Supabase.instance.dispose());
      final auth = Supabase.instance.client.auth;
      Future<void> switchUser(String user) async {
        final expires =
            DateTime.now()
                .add(const Duration(hours: 1))
                .millisecondsSinceEpoch ~/
            1000;
        final payload = base64Url
            .encode(utf8.encode(jsonEncode({'sub': user, 'exp': expires})))
            .replaceAll('=', '');
        await auth.recoverSession(
          jsonEncode({
            'access_token': 'eyJhbGciOiJIUzI1NiJ9.$payload.signature',
            'refresh_token': 'local-test-refresh',
            'token_type': 'bearer',
            'expires_in': 3600,
            'user': {
              'id': user,
              'aud': 'authenticated',
              'app_metadata': {},
              'user_metadata': {},
              'created_at': '2025-01-01T00:00:00Z',
            },
          }),
        );
      }

      await switchUser('account-a');
      final dio = ApiClient().dio;
      final previousInterceptors = dio.interceptors.toList();
      var pocketAccessAllowed = true;
      var ownershipChecks = 0;
      const pockets = [
        {
          'id': 1,
          'name': 'Main wallet',
          'type': 'cash',
          'balance': 100000,
          'currency': 'IDR',
        },
        {
          'id': 2,
          'name': 'Household wallet',
          'type': 'cash',
          'balance': 100000,
          'currency': 'IDR',
          'is_shared': true,
          'member_count': 2,
        },
      ];
      dio.interceptors.clear();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.path == '/pockets') {
              handler.resolve(Response(requestOptions: options, data: pockets));
            } else if (options.path == '/pockets/entry-eligible') {
              handler.resolve(
                Response(
                  requestOptions: options,
                  data: [
                    for (final pocket in pockets)
                      {
                        'eligible': true,
                        'roleName': pocket['id'] == 1
                            ? 'owner'
                            : 'custom writer',
                        'capability': 'transactions:write',
                        'capabilityGranted': true,
                        'allowedTransactionTypes': [
                          'expense',
                          'income',
                          'transfer',
                        ],
                        'pocket': pocket,
                      },
                  ],
                ),
              );
            } else if (options.path == '/pockets/2/entry-eligibility') {
              ownershipChecks++;
              expect(options.queryParameters['type'], 'expense');
              if (pocketAccessAllowed) {
                handler.resolve(
                  Response(
                    requestOptions: options,
                    data: {
                      'eligible': true,
                      'roleName': 'custom writer',
                      'capability': 'transactions:write',
                      'capabilityGranted': true,
                      'allowedTransactionTypes': [
                        'expense',
                        'income',
                        'transfer',
                      ],
                      'pocket': pockets[1],
                    },
                  ),
                );
              } else {
                handler.reject(
                  DioException(
                    requestOptions: options,
                    response: Response(
                      requestOptions: options,
                      statusCode: 403,
                    ),
                    type: DioExceptionType.badResponse,
                  ),
                );
              }
            } else {
              handler.reject(
                DioException(
                  requestOptions: options,
                  type: DioExceptionType.connectionError,
                ),
              );
            }
          },
        ),
      );
      addTearDown(() {
        dio.interceptors
          ..clear()
          ..addAll(previousInterceptors);
      });
      await tester.runAsync(() async {
        await PocketService().initialize();
        for (var i = 0; i < 3; i++) {
          final tx = Transaction(
            id: 'pocket-$i',
            userId: 'account-a',
            title: 'Indomaret',
            amount: 10000,
            type: TransactionType.expense,
            category: 'shopping',
            pocketId: 2,
            date: DateTime.now(),
          );
          await LocalTransactionRepository().saveServerTransactions([tx]);
          await EntryPreferenceMemory(userScope: 'account-a').recordSaved(
            savedTransaction: tx,
            currency: 'IDR',
            explicitFields: {EntryField.pocket, EntryField.category},
          );
        }
      });
      for (var i = 0; i < 3; i++) {
        await MerchantCategoryMemory(
          userScope: 'account-a',
        ).recordOverride(merchant: 'Indomaret', categoryId: 'shopping');
      }
      TransactionService().clearAll();
      await tester.pumpWidget(
        ChangeNotifierProvider<ThemeProvider>.value(
          value: ThemeProvider(),
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AddTransactionScreen(initialTitle: 'Indomaret'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 3)),
      );
      await settleMemory(tester);
      expect(
        find.text('Using your saved on-device category preference.'),
        findsOneWidget,
      );
      final pocketSelector = find.byKey(
        const ValueKey('transaction_pocket_selector'),
      );
      expect(tester.state<FormFieldState<int?>>(pocketSelector).value, 1);
      final pocketSuggestion = find.byKey(
        const ValueKey('entry_suggestion_pocket_2'),
      );
      expect(pocketSuggestion, findsOneWidget);
      pocketAccessAllowed = false;
      await tester.ensureVisible(pocketSuggestion);
      await tester.tap(pocketSuggestion);
      await settleMemory(tester);
      expect(
        tester.state<FormFieldState<int?>>(pocketSelector).value,
        1,
        reason: 'Revoked access must not change funding source',
      );
      expect(pocketSuggestion, findsNothing);
      pocketAccessAllowed = true;
      final merchantField = find.byKey(
        const ValueKey('transaction_title_merchant_field'),
      );
      await tester.ensureVisible(merchantField);
      await tester.enterText(merchantField, '');
      await tester.enterText(merchantField, 'Indomaret');
      await settleMemory(tester);
      await tester.ensureVisible(pocketSuggestion);
      await tester.tap(pocketSuggestion);
      await settleMemory(tester);
      expect(ownershipChecks, greaterThanOrEqualTo(3));
      expect(
        tester
            .state<FormFieldState<int?>>(
              find.byKey(const ValueKey('transaction_pocket_selector')),
            )
            .value,
        2,
      );

      final inspect = find.byKey(const ValueKey('inspect_entry_memory'));
      await tester.ensureVisible(inspect);
      await tester.tap(inspect);
      await settleMemory(tester);
      expect(find.text('Local entry memory'), findsOneWidget);
      await switchUser('account-b');
      await settleMemory(tester);
      expect(
        find.text('Local entry memory'),
        findsNothing,
        reason: 'Account changes must close the previous account inspector',
      );
      expect(
        find.byKey(const ValueKey('entry_suggestion_pocket_2')),
        findsNothing,
      );
      expect(
        find.text('Using your saved on-device category preference.'),
        findsNothing,
      );
      final title = find.byKey(
        const ValueKey('transaction_title_merchant_field'),
      );
      await tester.enterText(title, '');
      await tester.enterText(title, 'Indomaret');
      await settleMemory(tester);
      expect(
        tester
            .state<FormFieldState<String>>(
              find.byKey(const ValueKey('transaction_category_selector')),
            )
            .value,
        'food',
      );
      final decaySwitch = find.byKey(
        const ValueKey('merchant_category_decay_switch'),
      );
      await tester.ensureVisible(decaySwitch);
      await tester.tap(decaySwitch);
      await settleMemory(tester);
      expect(
        await MerchantCategoryMemory(userScope: 'account-b').isDecayEnabled(),
        isTrue,
      );
      expect(
        await MerchantCategoryMemory(userScope: 'account-a').isDecayEnabled(),
        isFalse,
      );
      expect(
        await MerchantCategoryMemory(
          userScope: 'account-b',
        ).preferredCategoryFor('Indomaret'),
        isNull,
      );
      expect(
        await MerchantCategoryMemory(
          userScope: 'account-a',
        ).preferredCategoryFor('Indomaret'),
        'shopping',
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await settleMemory(tester);
    },
  );

  testWidgets('manual category learns only after transaction save', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final service = TransactionService()..clearAll();
    service.addCachedTransactionForTesting(
      Transaction(
        id: 'shopping-example',
        title: 'Other store',
        amount: 10000,
        type: TransactionType.expense,
        category: 'shopping',
        date: DateTime.now(),
      ),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<ThemeProvider>.value(
        value: ThemeProvider(),
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AddTransactionScreen(
                      initialTitle: 'Indomaret',
                      initialAmount: 10000,
                    ),
                  ),
                ),
                child: const Text('New entry'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('New entry'));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 3)),
    );
    await tester.pumpAndSettle();
    final category = find.byKey(const ValueKey('recent_category_shopping'));
    await tester.ensureVisible(category);
    await tester.tap(category);
    await tester.pumpAndSettle();
    expect(
      await MerchantCategoryMemory().preferredCategoryFor('Indomaret'),
      isNull,
    );
    final save = find.widgetWithText(ElevatedButton, 'Save');
    final amountField = find.byKey(const ValueKey('transaction_amount_field'));
    await tester.ensureVisible(amountField);
    await tester.enterText(amountField, '');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(
      await MerchantCategoryMemory().preferredCategoryFor('Indomaret'),
      isNull,
    );
    expect(
      service.getAllTransactions(),
      hasLength(1),
      reason: 'Rejected form must not create financial or learning records',
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.ensureVisible(amountField);
    await tester.enterText(amountField, '10000');
    await tester.ensureVisible(save);
    await tester.runAsync(() async {
      await tester.tap(save);
      await Future<void>.delayed(const Duration(seconds: 2));
    });
    await tester.pumpAndSettle();
    expect(
      await tester.runAsync(
        () => EntryPreferenceMemory().inspectDetails('Indomaret'),
      ),
      contains(contains('category: shopping')),
    );
    expect(
      await MerchantCategoryMemory().preferredCategoryFor('Indomaret'),
      isNull,
      reason: 'One saved correction is below confidence threshold',
    );
    expect(
      service.getAllTransactions().where((tx) => tx.title == 'Indomaret'),
      hasLength(1),
    );

    await tester.runAsync(() => EntryPreferenceMemory().reset());
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New entry'));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 3)),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(save);
    await tester.runAsync(() async {
      await tester.tap(save);
      await Future<void>.delayed(const Duration(seconds: 2));
    });
    await tester.pumpAndSettle();
    expect(
      await MerchantCategoryMemory().preferredCategoryFor('Indomaret'),
      isNull,
      reason: 'Untouched defaults must not train themselves',
    );
    await settleMemory(tester);
  });

  testWidgets(
    'shows top five recent picks and applies verified merchant and category',
    (tester) async {
      final service = TransactionService()..clearAll();
      final now = DateTime.now();
      final history = [
        ('Starbucks', 'food', 4),
        ('KFC', 'food', 2),
        ('Tokopedia', 'shopping', 1),
        ('Netflix', 'entertainment', 1),
        ('Shell', 'transport', 1),
        ('Pertamina', 'transport', 1),
        ('Unverified Local Shop', 'shopping', 1),
      ];
      var id = 0;
      for (final (merchant, category, count) in history) {
        for (var i = 0; i < count; i++) {
          service.addCachedTransactionForTesting(
            Transaction(
              id: 'history-${id++}',
              title: merchant,
              amount: 10000,
              type: TransactionType.expense,
              category: category,
              date: now.subtract(Duration(minutes: id)),
            ),
          );
        }
      }

      await tester.pumpWidget(
        ChangeNotifierProvider<ThemeProvider>.value(
          value: ThemeProvider(),
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('en'),
            home: AddTransactionScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 3)),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('recent_merchant_picks')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('recent_category_picks')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('recent_merchant_id_food_1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('recent_merchant_id_shop_1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('recent_merchant_id_trans_4')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('recent_merchant_id_trans_3')),
        findsNothing,
      );
      expect(find.text('Unverified Local Shop'), findsNothing);

      await tester.ensureVisible(
        find.byKey(const ValueKey('recent_merchant_id_food_1')),
      );
      await tester.tap(find.byKey(const ValueKey('recent_merchant_id_food_1')));
      await settleMemory(tester);

      final titleField = tester.widget<TextField>(
        find.byKey(const ValueKey('transaction_title_merchant_field')),
      );
      expect(titleField.controller?.text, 'Starbucks');
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey('recent_category_food')),
            )
            .selected,
        isTrue,
      );

      final shoppingChip = find.byKey(
        const ValueKey('recent_category_shopping'),
      );
      await tester.ensureVisible(shoppingChip);
      await tester.tap(shoppingChip);
      await settleMemory(tester);
      expect(tester.widget<ChoiceChip>(shoppingChip).selected, isTrue);
    },
  );

  testWidgets(
    'applies local merchant category preference before catalog default',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      for (var i = 0; i < 3; i++) {
        await MerchantCategoryMemory().recordOverride(
          merchant: 'Indomaret',
          categoryId: 'shopping',
        );
      }
      final service = TransactionService()..clearAll();
      service.addCachedTransactionForTesting(
        Transaction(
          id: 'indomaret-history',
          title: 'Indomaret',
          amount: 10000,
          type: TransactionType.expense,
          category: 'food',
          date: DateTime.now(),
        ),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<ThemeProvider>.value(
          value: ThemeProvider(),
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('en'),
            home: AddTransactionScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 3)),
      );
      await tester.pumpAndSettle();

      final merchantPick = find.byKey(
        const ValueKey('recent_merchant_id_food_4'),
      );
      await tester.ensureVisible(merchantPick);
      await tester.tap(merchantPick);
      await settleMemory(tester);

      expect(
        tester
            .state<FormFieldState<String>>(
              find.byKey(const ValueKey('transaction_category_selector')),
            )
            .value,
        'shopping',
      );

      await tester.enterText(
        find.byKey(const ValueKey('transaction_title_merchant_field')),
        'Indomaret',
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await settleMemory(tester);

      expect(
        tester
            .state<FormFieldState<String>>(
              find.byKey(const ValueKey('transaction_category_selector')),
            )
            .value,
        'shopping',
      );
      expect(
        find.text('Using your saved on-device category preference.'),
        findsOneWidget,
      );

      final forget = find.byKey(const ValueKey('forget_merchant_category'));
      await tester.ensureVisible(forget);
      await tester.tap(forget);
      await settleMemory(tester);
      expect(
        await MerchantCategoryMemory().preferredCategoryFor('Indomaret'),
        isNull,
      );
      expect(
        find.text('Using your saved on-device category preference.'),
        findsNothing,
      );
      expect(
        tester
            .state<FormFieldState<String>>(
              find.byKey(const ValueKey('transaction_category_selector')),
            )
            .value,
        'shopping',
        reason: 'Forgetting must not silently change current transaction',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('transaction_title_merchant_field')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('transaction_title_merchant_field')),
        '',
      );
      await tester.pump();
      await tester.enterText(
        find.byKey(const ValueKey('transaction_title_merchant_field')),
        'Indomaret',
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .state<FormFieldState<String>>(
              find.byKey(const ValueKey('transaction_category_selector')),
            )
            .value,
        'food',
      );
      await MerchantCategoryMemory().recordOverride(
        merchant: 'Other merchant',
        categoryId: 'shopping',
      );
      await tester.runAsync(() async {
        final weak = Transaction(
          id: 'weak-memory',
          userId: 'guest_user',
          title: 'Indomaret',
          category: 'shopping',
          amount: 10000,
          type: TransactionType.expense,
          date: DateTime.now(),
        );
        await LocalTransactionRepository().saveServerTransactions([weak]);
        await EntryPreferenceMemory().recordSaved(
          savedTransaction: weak,
          currency: 'IDR',
          explicitFields: {EntryField.category},
        );
      });
      await MerchantCategoryMemory().recordOverride(
        merchant: 'Indomaret',
        categoryId: 'shopping',
      );
      final title = find.byKey(
        const ValueKey('transaction_title_merchant_field'),
      );
      await tester.ensureVisible(title);
      await tester.enterText(title, '');
      await tester.enterText(title, 'Indomaret');
      await settleMemory(tester);
      expect(
        find.text('Using your saved on-device category preference.'),
        findsNothing,
        reason: 'Weak memory must not override catalog default',
      );
      expect(
        tester
            .state<FormFieldState<String>>(
              find.byKey(const ValueKey('transaction_category_selector')),
            )
            .value,
        'food',
      );
      final reset = find.byKey(
        const ValueKey('reset_merchant_category_memory'),
      );
      await tester.ensureVisible(reset);
      await tester.tap(reset);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Cancel').last);
      await tester.pumpAndSettle();
      expect(
        (await MerchantCategoryMemory().suggest('Other merchant'))?.valueId,
        'shopping',
      );
      await tester.ensureVisible(reset);
      await tester.tap(reset);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Reset memory'));
      await settleMemory(tester);
      expect(
        await MerchantCategoryMemory().preferredCategoryFor('Other merchant'),
        isNull,
      );
      expect(service.getAllTransactions(), hasLength(1));
    },
  );

  testWidgets(
    'form metrics count start and lookup, and completion only after a durable save',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final service = TransactionService()..clearAll();
      final metrics = PersonalizationMetrics();
      await tester.runAsync(() => metrics.setEnabled(true));
      Future<Map<String, dynamic>> snapshot() async =>
          (await tester.runAsync(() => metrics.inspect()))!;
      // Metrics writes are fire-and-forget SQLite I/O that finish outside the
      // fake clock; poll a bounded window. Absence checks use the same window
      // so a wrongly recorded completion would have time to appear.
      Future<Map<String, dynamic>> waitForMetric(String key) async {
        for (var i = 0; i < 40; i++) {
          final data = await snapshot();
          if (data[key] != null) return data;
          await tester.pump(const Duration(milliseconds: 100));
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)),
          );
        }
        return snapshot();
      }

      await tester.pumpWidget(
        ChangeNotifierProvider<ThemeProvider>.value(
          value: ThemeProvider(),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AddTransactionScreen(
                        initialTitle: 'Indomaret',
                        initialAmount: 10000,
                      ),
                    ),
                  ),
                  child: const Text('New entry'),
                ),
              ),
            ),
          ),
        ),
      );
      Future<void> openForm() async {
        await tester.tap(find.text('New entry'));
        await tester.pumpAndSettle();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(seconds: 3)),
        );
        await settleMemory(tester);
      }

      await openForm();
      var data = await waitForMetric('lookupCount');
      expect(data['entryStarted'], 1);
      expect(
        data['lookupCount'],
        greaterThanOrEqualTo(1),
        reason: 'Initial merchant lookup is timed',
      );
      expect(
        (data['lookupColdMicros'] as List?)?.length,
        1,
        reason: 'Only the first lookup in a form instance is cold',
      );
      expect(data['entryCompleted'], isNull);
      expect(data['completionMicros'], isNull);

      Navigator.of(tester.element(find.byType(AddTransactionScreen))).pop();
      await settleMemory(tester);
      data = await waitForMetric('entryCompleted');
      expect(data['entryCompleted'], isNull, reason: 'Cancel never completes');
      expect(data['completionMicros'], isNull);

      await openForm();
      data = await snapshot();
      expect(data['entryStarted'], 2);
      final amountField = find.byKey(
        const ValueKey('transaction_amount_field'),
      );
      final save = find.widgetWithText(ElevatedButton, 'Save');
      await tester.ensureVisible(amountField);
      await tester.enterText(amountField, '');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await settleMemory(tester);
      data = await waitForMetric('entryCompleted');
      expect(
        data['entryCompleted'],
        isNull,
        reason: 'Rejected save never completes',
      );
      expect(data['completionMicros'], isNull);
      expect(service.getAllTransactions(), isEmpty);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.ensureVisible(amountField);
      await tester.enterText(amountField, '10000');
      await tester.ensureVisible(save);
      await tester.runAsync(() async {
        await tester.tap(save);
        await Future<void>.delayed(const Duration(seconds: 2));
      });
      await settleMemory(tester);
      expect(
        service.getAllTransactions().where((tx) => tx.title == 'Indomaret'),
        hasLength(1),
      );
      expect(find.byType(AddTransactionScreen), findsNothing);
      data = await waitForMetric('completionMicros');
      expect(data['entryCompleted'], 1);
      expect((data['completionMicros'] as List?)?.length, 1);
      expect(data['entryStarted'], 2);
      expect(
        jsonEncode(data),
        isNot(contains('Indomaret')),
        reason: 'Diagnostics stay content-free',
      );
    },
  );
}
