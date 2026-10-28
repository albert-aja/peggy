import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/models/auto_categorization_rule.dart';
import 'package:peggy/domain/services/auto_categorization_rule_service.dart';
import 'package:peggy/presentation/screens/auto_categorization_rules_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AutoCategorizationRuleService().initialize();
  });

  group('AutoCategorizationRule Model & Matching Engine Tests', () {
    test('Regex pattern correctly matches candidate text', () {
      final rule = AutoCategorizationRule(
        id: 'r_pln',
        name: 'PLN Token',
        patternType: RulePatternType.regex,
        pattern: r'PLN|Token|Listrik',
        caseSensitive: false,
        targetCategoryId: 'utilities',
        targetEssentiality: RuleEssentiality.needs,
      );

      expect(rule.matches('Beli Token Listrik 100rb'), isTrue);
      expect(rule.matches('Tagihan PLN Bulanan'), isTrue);
      expect(rule.matches('Kopi Kenangan'), isFalse);
    });

    test('Case-sensitive matching respects exact casing', () {
      final ruleCaseInsensitive = AutoCategorizationRule(
        id: 'r_ci',
        name: 'Case Insensitive',
        patternType: RulePatternType.contains,
        pattern: 'netflix',
        caseSensitive: false,
        targetCategoryId: 'entertainment',
      );

      final ruleCaseSensitive = AutoCategorizationRule(
        id: 'r_cs',
        name: 'Case Sensitive',
        patternType: RulePatternType.contains,
        pattern: 'NETFLIX',
        caseSensitive: true,
        targetCategoryId: 'entertainment',
      );

      expect(ruleCaseInsensitive.matches('netflix subscription'), isTrue);
      expect(ruleCaseInsensitive.matches('NETFLIX SUBSCRIPTION'), isTrue);

      expect(ruleCaseSensitive.matches('NETFLIX SUBSCRIPTION'), isTrue);
      expect(ruleCaseSensitive.matches('netflix subscription'), isFalse);
    });

    test('Contains keyword matching supports comma and pipe separated tokens', () {
      final rule = AutoCategorizationRule(
        id: 'r_contains',
        name: 'Groceries',
        patternType: RulePatternType.contains,
        pattern: 'Indomaret, Alfamart, Superindo',
        caseSensitive: false,
        targetCategoryId: 'food',
      );

      expect(rule.matches('Belanja di Indomaret Point'), isTrue);
      expect(rule.matches('Alfamart Express'), isTrue);
      expect(rule.matches('Superindo Dago'), isTrue);
      expect(rule.matches('Starbucks Reserve'), isFalse);
    });

    test('Exact match, startsWith and endsWith pattern types operate strictly', () {
      final exactRule = AutoCategorizationRule(
        id: 'r_exact',
        name: 'Exact Match',
        patternType: RulePatternType.exact,
        pattern: 'Gojek',
        targetCategoryId: 'transport',
      );

      expect(exactRule.matches('Gojek'), isTrue);
      expect(exactRule.matches('Gojek Ride'), isFalse);

      final startsRule = AutoCategorizationRule(
        id: 'r_starts',
        name: 'Starts With',
        patternType: RulePatternType.startsWith,
        pattern: 'QRIS',
        targetCategoryId: 'shopping',
      );

      expect(startsRule.matches('QRIS Toko Makmur'), isTrue);
      expect(startsRule.matches('Bayar QRIS'), isFalse);

      final endsRule = AutoCategorizationRule(
        id: 'r_ends',
        name: 'Ends With',
        patternType: RulePatternType.endsWith,
        pattern: 'Mart',
        targetCategoryId: 'food',
      );

      expect(endsRule.matches('Hero Super Mart'), isTrue);
      expect(endsRule.matches('Mart Hero'), isFalse);
    });

    test('Malformed regex pattern safely handled without crashing', () {
      final malformedRule = AutoCategorizationRule(
        id: 'r_malformed',
        name: 'Malformed Pattern',
        patternType: RulePatternType.regex,
        pattern: r'([unclosed_group',
        targetCategoryId: 'utilities',
      );

      expect(malformedRule.validatePattern(), isNotNull);
      expect(malformedRule.matches('Any text'), isFalse);
    });

    test('Amount boundaries filter evaluation matches', () {
      final highValueRule = AutoCategorizationRule(
        id: 'r_high',
        name: 'Large Tech Purchases',
        patternType: RulePatternType.contains,
        pattern: 'Apple',
        targetCategoryId: 'shopping',
        minAmount: 1000000,
      );

      expect(highValueRule.matches('Apple Store', amount: 500000), isFalse);
      expect(highValueRule.matches('Apple Store', amount: 2000000), isTrue);
    });

    test('Priority ordering ensures lower priority rule matches first', () {
      final service = AutoCategorizationRuleService();

      // Rule 1: High Priority (10) -> Transportation
      final rule1 = AutoCategorizationRule(
        id: 'r_trans',
        name: 'Grab Transport',
        patternType: RulePatternType.contains,
        pattern: 'Grab',
        targetCategoryId: 'transport',
        priority: 10,
      );

      // Rule 2: Low Priority (20) -> Food
      final rule2 = AutoCategorizationRule(
        id: 'r_food',
        name: 'GrabFood',
        patternType: RulePatternType.contains,
        pattern: 'Grab',
        targetCategoryId: 'food',
        priority: 20,
      );

      service.addRule(rule1);
      service.addRule(rule2);

      final match = service.match('Grab Booking');
      expect(match, isNotNull);
      expect(match!.targetCategoryId, equals('transport'));
      expect(match.rule.id, equals('r_trans'));
    });

    test('JSON serialization round-trip preserves all attributes', () {
      final original = AutoCategorizationRule(
        id: 'uuid_123',
        name: 'Electricity Bills',
        patternType: RulePatternType.regex,
        pattern: r'PLN|Token',
        caseSensitive: true,
        targetCategoryId: 'utilities',
        targetSubcategoryId: 'util_elec',
        targetEssentiality: RuleEssentiality.needs,
        targetTags: const ['bills', 'monthly'],
        minAmount: 50000,
        maxAmount: 2000000,
        priority: 5,
        isEnabled: true,
        matchCount: 14,
      );

      final json = original.toJson();
      final restored = AutoCategorizationRule.fromJson(json);

      expect(restored.id, equals(original.id));
      expect(restored.name, equals(original.name));
      expect(restored.patternType, equals(original.patternType));
      expect(restored.pattern, equals(original.pattern));
      expect(restored.caseSensitive, equals(original.caseSensitive));
      expect(restored.targetCategoryId, equals(original.targetCategoryId));
      expect(restored.targetSubcategoryId, equals(original.targetSubcategoryId));
      expect(restored.targetEssentiality, equals(original.targetEssentiality));
      expect(restored.targetTags, equals(original.targetTags));
      expect(restored.minAmount, equals(original.minAmount));
      expect(restored.maxAmount, equals(original.maxAmount));
      expect(restored.priority, equals(original.priority));
      expect(restored.isEnabled, equals(original.isEnabled));
      expect(restored.matchCount, equals(original.matchCount));
    });

    test('Interactive sandbox pattern tester evaluates correctly', () {
      final service = AutoCategorizationRuleService();

      final res1 = service.testPattern(
        pattern: r'PLN|Token',
        patternType: RulePatternType.regex,
        sampleText: 'PEMBELIAN TOKEN LISTRIK 100K',
      );
      expect(res1.isMatch, isTrue);
      expect(res1.error, isNull);

      final res2 = service.testPattern(
        pattern: r'[broken_regex',
        patternType: RulePatternType.regex,
        sampleText: 'Sample text',
      );
      expect(res2.isMatch, isFalse);
      expect(res2.error, isNotNull);
    });

    test('Service matches candidate and increments hit statistics', () {
      final service = AutoCategorizationRuleService();
      final initialHits = service.rules
          .firstWhere((r) => r.id == 'default_rule_pln_token')
          .matchCount;

      final result = service.match('Beli Token Listrik PLN 50K');
      expect(result, isNotNull);
      expect(result!.targetCategoryId, equals('utilities'));
      expect(result.targetEssentiality, equals(RuleEssentiality.needs));
      expect(result.targetTags, contains('bills'));

      final updatedRule = service.rules
          .firstWhere((r) => r.id == 'default_rule_pln_token');
      expect(updatedRule.matchCount, equals(initialHits + 1));
      expect(updatedRule.lastMatchedAt, isNotNull);
    });
  });

  group('AutoCategorizationRulesScreen Widget Tests', () {
    testWidgets('mounts, renders KPI cards and starter default rules', (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(
          home: AutoCategorizationRulesScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Check title and KPI cards
      expect(find.text('Auto-Categorization Rules'), findsOneWidget);
      expect(find.text('Total Rules'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Auto Matches'), findsOneWidget);

      // Check starter rules loaded
      expect(find.text('PLN Electricity & Token'), findsOneWidget);
      expect(find.text('Indomaret & Alfamart Groceries'), findsOneWidget);
      expect(find.text('Grab & Gojek Transport'), findsOneWidget);
    });

    testWidgets('toggling switch disables rule', (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(
          home: AutoCategorizationRulesScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final switches = find.byType(Switch);
      expect(switches, findsWidgets);

      // Toggle first rule off
      await tester.tap(switches.first);
      await tester.pumpAndSettle();

      final service = AutoCategorizationRuleService();
      expect(service.rules.first.isEnabled, isFalse);
    });

    testWidgets('New Rule button opens editor sheet with test sandbox', (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(
          home: AutoCategorizationRulesScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap New Rule FAB
      await tester.tap(find.text('New Rule'));
      await tester.pumpAndSettle();

      expect(find.text('New Categorization Rule'), findsOneWidget);
      expect(find.text('Interactive Test Sandbox'), findsOneWidget);
      expect(find.text('Action & Categorization'), findsOneWidget);
    });
  });
}
