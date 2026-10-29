import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/models/auto_categorization_rule.dart';
import 'package:peggy/data/models/smart_rule_suggestion.dart';
import 'package:peggy/domain/services/auto_categorization_rule_service.dart';
import 'package:peggy/domain/services/smart_rule_suggester_service.dart';
import 'package:peggy/presentation/widgets/smart_rule_suggestion_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AutoCategorizationRuleService().initialize();
    await SmartRuleSuggesterService().clearAll();
    await SmartRuleSuggesterService().initialize();
  });

  group('HeuristicPatternExtractor Tests', () {
    test('Cleans transaction prefixes and noisy numbers from merchant', () {
      final brand1 = HeuristicPatternExtractor.extractCleanBrand(
        'QRIS - STARBUCKS COFFEE INDONESIA 012',
      );
      expect(brand1, contains('Starbucks'));

      final brand2 = HeuristicPatternExtractor.extractCleanBrand(
        'TRSF KOPI KENANGAN CABANG 02',
      );
      expect(brand2, contains('Kopi Kenangan'));

      final brand3 = HeuristicPatternExtractor.extractCleanBrand('NETFLIX.COM');
      expect(brand3, contains('Netflix'));
    });

    test('Extracts salient keyword for contains matching', () {
      final keyword1 = HeuristicPatternExtractor.extractKeyword(
        'STARBUCKS RESERVE',
      );
      expect(keyword1, equals('Starbucks'));

      final keyword2 = HeuristicPatternExtractor.extractKeyword(
        'Kopi Kenangan',
      );
      expect(keyword2, equals('Kopi Kenangan'));
    });

    test('Extracts regex pattern with word boundaries and case-insensitivity', () {
      final regex = HeuristicPatternExtractor.extractRegex('Starbucks');
      expect(regex, equals(r'\bStarbucks\b'));

      final pattern = RegExp(regex, caseSensitive: false);
      expect(pattern.hasMatch('Bought Starbucks coffee'), isTrue);
      expect(pattern.hasMatch('starbucks iced latte'), isTrue);
    });
  });

  group('SmartRuleSuggestion and Record Serialization Tests', () {
    test('MerchantReclassificationRecord serializes and deserializes cleanly', () {
      final record = MerchantReclassificationRecord(
        merchant: 'Kopi Kenangan',
        normalizedMerchant: 'kopi kenangan',
        targetCategoryId: 'food',
        count: 3,
        firstObservedAt: DateTime(2026, 10, 1),
        lastObservedAt: DateTime(2026, 10, 29),
      );

      final json = record.toJson();
      final revived = MerchantReclassificationRecord.fromJson(json);

      expect(revived.merchant, equals(record.merchant));
      expect(revived.normalizedMerchant, equals(record.normalizedMerchant));
      expect(revived.targetCategoryId, equals(record.targetCategoryId));
      expect(revived.count, equals(3));
      expect(revived.dismissed, isFalse);
    });

    test('SmartRuleSuggestion serializes and deserializes cleanly', () {
      final suggestion = SmartRuleSuggestion(
        merchant: 'Starbucks Coffee',
        normalizedMerchant: 'starbucks coffee',
        cleanBrand: 'Starbucks Coffee',
        targetCategoryId: 'food',
        reclassificationCount: 3,
        suggestedName: 'Auto-Rule: Starbucks Coffee',
        suggestedPatternType: RulePatternType.contains,
        suggestedPattern: 'Starbucks',
        suggestedRegexPattern: r'(?i)\bStarbucks\b',
        suggestedExactPattern: 'Starbucks Coffee',
        suggestedStartsWithPattern: 'Starbucks',
        suggestedEssentiality: RuleEssentiality.wants,
      );

      final json = suggestion.toJson();
      final revived = SmartRuleSuggestion.fromJson(json);

      expect(revived.merchant, equals('Starbucks Coffee'));
      expect(revived.cleanBrand, equals('Starbucks Coffee'));
      expect(revived.suggestedPattern, equals('Starbucks'));
      expect(revived.suggestedPatternType, equals(RulePatternType.contains));
      expect(revived.suggestedEssentiality, equals(RuleEssentiality.wants));
    });
  });

  group('SmartRuleSuggesterService Pattern Miner Engine Tests', () {
    test('Tracks count and triggers suggestion only upon reaching threshold (>= 3)', () async {
      final service = SmartRuleSuggesterService();
      service.threshold = 3;

      // 1st occurrence -> count 1, returns null
      final s1 = await service.recordManualReclassification(
        merchant: 'Kopi Tuku',
        targetCategoryId: 'food',
      );
      expect(s1, isNull);

      // 2nd occurrence -> count 2, returns null
      final s2 = await service.recordManualReclassification(
        merchant: 'Kopi Tuku',
        targetCategoryId: 'food',
      );
      expect(s2, isNull);

      // 3rd occurrence -> count 3, triggers SmartRuleSuggestion
      final s3 = await service.recordManualReclassification(
        merchant: 'Kopi Tuku',
        targetCategoryId: 'food',
      );
      expect(s3, isNotNull);
      expect(s3!.merchant, equals('Kopi Tuku'));
      expect(s3.targetCategoryId, equals('food'));
      expect(s3.reclassificationCount, equals(3));
    });

    test('Suppresses prompt if merchant is already covered by an active rule with same category', () async {
      final ruleService = AutoCategorizationRuleService();
      final suggesterService = SmartRuleSuggesterService();
      suggesterService.threshold = 3;

      // Add active rule for Starbucks -> food
      await ruleService.addRule(
        AutoCategorizationRule(
          id: 'test_starbucks_rule',
          name: 'Starbucks Rule',
          pattern: 'Starbucks',
          targetCategoryId: 'food',
        ),
      );

      // Reclassify 3 times
      await suggesterService.recordManualReclassification(
        merchant: 'Starbucks Coffee',
        targetCategoryId: 'food',
      );
      await suggesterService.recordManualReclassification(
        merchant: 'Starbucks Coffee',
        targetCategoryId: 'food',
      );
      final s3 = await suggesterService.recordManualReclassification(
        merchant: 'Starbucks Coffee',
        targetCategoryId: 'food',
        ruleService: ruleService,
      );

      // Should be null because rule already categorizes Starbucks into 'food'
      expect(s3, isNull);
    });

    test('Allows suggestion if existing rule misclassifies or targets a different category', () async {
      final ruleService = AutoCategorizationRuleService();
      final suggesterService = SmartRuleSuggesterService();
      suggesterService.threshold = 3;

      // Existing rule categorizes to 'shopping'
      await ruleService.addRule(
        AutoCategorizationRule(
          id: 'test_tuku_shopping',
          name: 'Generic Store',
          pattern: 'Tuku',
          targetCategoryId: 'shopping',
        ),
      );

      // User explicitly reclassifies to 'food' 3 times
      await suggesterService.recordManualReclassification(
        merchant: 'Tuku Kemang',
        targetCategoryId: 'food',
      );
      await suggesterService.recordManualReclassification(
        merchant: 'Tuku Kemang',
        targetCategoryId: 'food',
      );
      final s3 = await suggesterService.recordManualReclassification(
        merchant: 'Tuku Kemang',
        targetCategoryId: 'food',
        ruleService: ruleService,
      );

      // Suggestion should trigger so user can create rule to override
      expect(s3, isNotNull);
      expect(s3!.targetCategoryId, equals('food'));
    });

    test('Dismissed suggestions are not re-prompted', () async {
      final service = SmartRuleSuggesterService();
      service.threshold = 3;

      for (int i = 0; i < 3; i++) {
        await service.recordManualReclassification(
          merchant: 'Mie Gacoan',
          targetCategoryId: 'food',
        );
      }

      // Dismiss suggestion
      await service.dismissSuggestion('Mie Gacoan');

      // 4th reclassification should be suppressed
      final s4 = await service.recordManualReclassification(
        merchant: 'Mie Gacoan',
        targetCategoryId: 'food',
      );
      expect(s4, isNull);

      final pending = service.getPendingSuggestions();
      expect(pending.any((p) => p.merchant == 'Mie Gacoan'), isFalse);
    });

    test('Converted suggestions are marked and suppressed from future prompts', () async {
      final service = SmartRuleSuggesterService();
      service.threshold = 3;

      for (int i = 0; i < 3; i++) {
        await service.recordManualReclassification(
          merchant: 'Alfamart Point',
          targetCategoryId: 'shopping',
        );
      }

      // Mark converted
      await service.markConverted('Alfamart Point', 'rule_alfa_123');

      // 4th time
      final s4 = await service.recordManualReclassification(
        merchant: 'Alfamart Point',
        targetCategoryId: 'shopping',
      );
      expect(s4, isNull);

      final record = service.getRecord('Alfamart Point', 'shopping');
      expect(record?.convertedRuleId, equals('rule_alfa_123'));
    });
  });

  group('SmartRuleSuggestionSheet Widget Tests', () {
    testWidgets('Renders pre-populated fields and live pattern validator badge', (tester) async {
      final ruleService = AutoCategorizationRuleService();
      final suggesterService = SmartRuleSuggesterService();

      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final suggestion = SmartRuleSuggestion(
        merchant: 'Starbucks Reserve Senayan',
        normalizedMerchant: 'starbucks reserve senayan',
        cleanBrand: 'Starbucks',
        targetCategoryId: 'food',
        reclassificationCount: 3,
        suggestedName: 'Auto-Rule: Starbucks',
        suggestedPatternType: RulePatternType.contains,
        suggestedPattern: 'Starbucks',
        suggestedRegexPattern: r'\bStarbucks\b',
        suggestedExactPattern: 'Starbucks Reserve Senayan',
        suggestedStartsWithPattern: 'Starbucks',
        suggestedEssentiality: RuleEssentiality.wants,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SmartRuleSuggestionSheet(
              suggestion: suggestion,
              ruleService: ruleService,
              suggesterService: suggesterService,
            ),
          ),
        ),
      );

      expect(find.text('Automate Categorization?'), findsOneWidget);
      expect(find.text('Auto-Rule: Starbucks'), findsOneWidget);
      expect(find.text('Starbucks'), findsOneWidget);
      expect(find.text('Contains Keyword'), findsOneWidget);
      expect(find.text('Create Auto-Rule'), findsOneWidget);
      expect(find.text("Don't Suggest Again"), findsOneWidget);

      // Check live match badge
      expect(
        find.text('✓ Matches sample: "Starbucks Reserve Senayan"'),
        findsOneWidget,
      );
    });

    testWidgets('Tapping Create Auto-Rule persists new rule and marks miner converted', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final ruleService = AutoCategorizationRuleService();
      final suggesterService = SmartRuleSuggesterService();
      suggesterService.threshold = 3;

      // Set up reclassification records
      for (int i = 0; i < 3; i++) {
        await suggesterService.recordManualReclassification(
          merchant: 'Kopi Kenangan BDG',
          targetCategoryId: 'food',
        );
      }

      final suggestion = suggesterService.getPendingSuggestions().first;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SmartRuleSuggestionSheet(
              suggestion: suggestion,
              ruleService: ruleService,
              suggesterService: suggesterService,
            ),
          ),
        ),
      );

      // Tap Create Auto-Rule
      await tester.tap(find.text('Create Auto-Rule'));
      await tester.pumpAndSettle();

      // Rule should now be saved in ruleService
      final createdRule = ruleService.rules.firstWhere(
        (r) => r.targetCategoryId == 'food' && r.name.contains('Kopi Kenangan'),
      );
      expect(createdRule, isNotNull);
      expect(createdRule.matches('Kopi Kenangan BDG'), isTrue);

      // Miner should mark record converted
      final record = suggesterService.getRecord('Kopi Kenangan BDG', 'food');
      expect(record?.convertedRuleId, equals(createdRule.id));
    });

    testWidgets('Tapping Don\'t Suggest Again marks miner record dismissed', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final ruleService = AutoCategorizationRuleService();
      final suggesterService = SmartRuleSuggesterService();
      suggesterService.threshold = 3;

      for (int i = 0; i < 3; i++) {
        await suggesterService.recordManualReclassification(
          merchant: 'GrabFood Order',
          targetCategoryId: 'food',
        );
      }

      final suggestion = suggesterService.getPendingSuggestions().first;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SmartRuleSuggestionSheet(
              suggestion: suggestion,
              ruleService: ruleService,
              suggesterService: suggesterService,
            ),
          ),
        ),
      );

      await tester.tap(find.text("Don't Suggest Again"));
      await tester.pumpAndSettle();

      final record = suggesterService.getRecord('GrabFood Order', 'food');
      expect(record?.dismissed, isTrue);
    });
  });
}
