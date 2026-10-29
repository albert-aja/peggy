import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/models/auto_categorization_rule.dart';
import 'package:peggy/data/models/rule_diagnostic_issue.dart';
import 'package:peggy/domain/services/auto_categorization_rule_service.dart';
import 'package:peggy/presentation/screens/auto_categorization_rules_screen.dart';
import 'package:peggy/presentation/widgets/rule_diagnostics_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AutoCategorizationRuleService().initialize();
  });

  group('RuleShadowingLinter Static Diagnostic Analyzer Tests', () {
    test('Detects complete shadowing when contains rule precedes more specific contains rule', () {
      final ruleGrab = AutoCategorizationRule(
        id: 'r_grab',
        name: 'Grab Transport',
        patternType: RulePatternType.contains,
        pattern: 'Grab',
        priority: 10,
        targetCategoryId: 'transport',
      );

      final ruleGrabFood = AutoCategorizationRule(
        id: 'r_grabfood',
        name: 'GrabFood Meal',
        patternType: RulePatternType.contains,
        pattern: 'GrabFood',
        priority: 20,
        targetCategoryId: 'food',
      );

      final issues = RuleShadowingLinter.analyze([ruleGrab, ruleGrabFood]);
      expect(issues.length, equals(1));

      final issue = issues.first;
      expect(issue.higherPriorityRule.id, equals('r_grab'));
      expect(issue.shadowedRule.id, equals('r_grabfood'));
      expect(issue.issueType, equals(RuleLintIssueType.completeShadowing));
      expect(issue.severity, equals(RuleLintSeverity.error));
      expect(issue.sampleCollisionText, equals('GrabFood'));
      expect(issue.canAutoFix, isTrue);
    });

    test('Detects complete shadowing when contains rule precedes regex rule', () {
      final ruleGrab = AutoCategorizationRule(
        id: 'r_grab',
        name: 'Grab All',
        patternType: RulePatternType.contains,
        pattern: 'Grab',
        priority: 10,
        targetCategoryId: 'transport',
      );

      final ruleGrabFoodRegex = AutoCategorizationRule(
        id: 'r_grabfood_regex',
        name: 'GrabFood Regex',
        patternType: RulePatternType.regex,
        pattern: r'\bGrabFood\b',
        priority: 20,
        targetCategoryId: 'food',
      );

      final issues = RuleShadowingLinter.analyze([ruleGrab, ruleGrabFoodRegex]);
      expect(issues.length, equals(1));

      final issue = issues.first;
      expect(issue.higherPriorityRule.id, equals('r_grab'));
      expect(issue.shadowedRule.id, equals('r_grabfood_regex'));
      expect(issue.issueType, equals(RuleLintIssueType.completeShadowing));
      expect(issue.severity, equals(RuleLintSeverity.error));
    });

    test('Detects shadowing when shorter startsWith rule precedes longer startsWith rule', () {
      final ruleStarbucks = AutoCategorizationRule(
        id: 'r_sbux_short',
        name: 'Starbucks Generic',
        patternType: RulePatternType.startsWith,
        pattern: 'Starbucks',
        priority: 10,
        targetCategoryId: 'food',
      );

      final ruleStarbucksReserve = AutoCategorizationRule(
        id: 'r_sbux_long',
        name: 'Starbucks Reserve Luxury',
        patternType: RulePatternType.startsWith,
        pattern: 'Starbucks Reserve',
        priority: 20,
        targetCategoryId: 'entertainment',
      );

      final issues = RuleShadowingLinter.analyze([ruleStarbucks, ruleStarbucksReserve]);
      expect(issues.length, equals(1));
      expect(issues.first.issueType, equals(RuleLintIssueType.completeShadowing));
      expect(issues.first.severity, equals(RuleLintSeverity.error));
    });

    test('Detects wildcard regex catch-all rule blocking subsequent rules', () {
      final ruleCatchAll = AutoCategorizationRule(
        id: 'r_wildcard',
        name: 'Catch-All Regex',
        patternType: RulePatternType.regex,
        pattern: '.*',
        priority: 10,
        targetCategoryId: 'other',
      );

      final ruleNetflix = AutoCategorizationRule(
        id: 'r_netflix',
        name: 'Netflix Sub',
        patternType: RulePatternType.contains,
        pattern: 'Netflix',
        priority: 20,
        targetCategoryId: 'entertainment',
      );

      final issues = RuleShadowingLinter.analyze([ruleCatchAll, ruleNetflix]);
      expect(issues.length, equals(1));
      expect(issues.first.explanation, contains('Wildcard regex'));
    });

    test('Disjoint amount boundaries prevent false-positive shadowing', () {
      final ruleGrabBig = AutoCategorizationRule(
        id: 'r_grab_big',
        name: 'Grab Corporate Expense',
        patternType: RulePatternType.contains,
        pattern: 'Grab',
        priority: 10,
        targetCategoryId: 'business',
        minAmount: 1000000, // Only transactions >= 1,000,000
      );

      final ruleGrabFoodSmall = AutoCategorizationRule(
        id: 'r_grab_small',
        name: 'GrabFood Snack',
        patternType: RulePatternType.contains,
        pattern: 'GrabFood',
        priority: 20,
        targetCategoryId: 'food',
        maxAmount: 200000, // Only transactions <= 200,000
      );

      // Amount ranges do not overlap -> no shadowing
      final issues = RuleShadowingLinter.analyze([ruleGrabBig, ruleGrabFoodSmall]);
      expect(issues, isEmpty);
    });

    test('Disjoint merchant patterns produce zero lint issues', () {
      final ruleSpotify = AutoCategorizationRule(
        id: 'r_spotify',
        name: 'Spotify Music',
        patternType: RulePatternType.contains,
        pattern: 'Spotify',
        priority: 10,
        targetCategoryId: 'entertainment',
      );

      final ruleNetflix = AutoCategorizationRule(
        id: 'r_netflix',
        name: 'Netflix Video',
        patternType: RulePatternType.contains,
        pattern: 'Netflix',
        priority: 20,
        targetCategoryId: 'entertainment',
      );

      final issues = RuleShadowingLinter.analyze([ruleSpotify, ruleNetflix]);
      expect(issues, isEmpty);
    });
  });

  group('AutoCategorizationRuleService Diagnostic Auto-Fix Tests', () {
    test('1-tap applyLintAutoFix reorders rules and resolves shadowing conflict', () async {
      final service = AutoCategorizationRuleService();
      await service.resetToDefaults();

      // Create shadowing conflict: Grab (priority 10) before GrabFood (priority 20)
      final ruleGrab = AutoCategorizationRule(
        id: 'rf_grab',
        name: 'Grab Transport',
        patternType: RulePatternType.contains,
        pattern: 'Grab',
        priority: 10,
        targetCategoryId: 'transport',
      );

      final ruleGrabFood = AutoCategorizationRule(
        id: 'rf_grabfood',
        name: 'GrabFood Delivery',
        patternType: RulePatternType.contains,
        pattern: 'GrabFood',
        priority: 20,
        targetCategoryId: 'food',
      );

      await service.addRule(ruleGrab);
      await service.addRule(ruleGrabFood);

      // Verify conflict detected
      var issues = service.runDiagnosticLint();
      final grabConflict = issues.firstWhere(
        (iss) => iss.higherPriorityRule.id == 'rf_grab' && iss.shadowedRule.id == 'rf_grabfood',
      );
      expect(grabConflict, isNotNull);

      // Apply 1-tap auto-fix
      final fixed = await service.applyLintAutoFix(grabConflict);
      expect(fixed, isTrue);

      // Re-run diagnostic lint -> GrabFood now runs before Grab, so conflict is resolved!
      issues = service.runDiagnosticLint();
      expect(
        issues.any((iss) => iss.higherPriorityRule.id == 'rf_grab' && iss.shadowedRule.id == 'rf_grabfood'),
        isFalse,
      );

      // Verify runtime evaluation now routes GrabFood to food and Grab to transport
      final matchGrabFood = service.match('GrabFood Delivery Kemang');
      expect(matchGrabFood?.targetCategoryId, equals('food'));

      final matchGrabCar = service.match('GrabCar Airport Transfer');
      expect(matchGrabCar?.targetCategoryId, equals('transport'));
    });

    test('resolveAllLintAutoFixes resolves all fixable conflicts in bulk', () async {
      final service = AutoCategorizationRuleService();
      await service.resetToDefaults();

      // Conflict 1: Grab (P10) shadows GrabFood (P20)
      await service.addRule(
        AutoCategorizationRule(
          id: 'b_grab',
          name: 'Grab All',
          pattern: 'Grab',
          priority: 10,
          targetCategoryId: 'transport',
        ),
      );
      await service.addRule(
        AutoCategorizationRule(
          id: 'b_grabfood',
          name: 'GrabFood',
          pattern: 'GrabFood',
          priority: 20,
          targetCategoryId: 'food',
        ),
      );

      // Conflict 2: Indomaret (P30) shadows Indomaret Point (P40)
      await service.addRule(
        AutoCategorizationRule(
          id: 'b_indo',
          name: 'Indomaret Generic',
          pattern: 'Indomaret',
          priority: 30,
          targetCategoryId: 'groceries',
        ),
      );
      await service.addRule(
        AutoCategorizationRule(
          id: 'b_indopoint',
          name: 'Indomaret Point Cafe',
          pattern: 'Indomaret Point',
          priority: 40,
          targetCategoryId: 'food',
        ),
      );

      var issues = service.runDiagnosticLint();
      expect(issues.length, greaterThanOrEqualTo(2));

      // Resolve all with 1 call
      final fixedCount = await service.resolveAllLintAutoFixes();
      expect(fixedCount, greaterThanOrEqualTo(2));

      // Remaining issues should be zero
      final remaining = service.runDiagnosticLint();
      expect(remaining.where((i) => i.canAutoFix), isEmpty);
    });
  });

  group('RuleDiagnosticsSheet & Screen Integration Widget Tests', () {
    testWidgets('Renders diagnostic sheet with collision details and 1-tap promote button', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final service = AutoCategorizationRuleService();
      await service.resetToDefaults();

      await service.addRule(
        AutoCategorizationRule(
          id: 'w_grab',
          name: 'Grab Transport',
          pattern: 'Grab',
          priority: 10,
          targetCategoryId: 'transport',
        ),
      );
      await service.addRule(
        AutoCategorizationRule(
          id: 'w_grabfood',
          name: 'GrabFood Delivery',
          pattern: 'GrabFood',
          priority: 20,
          targetCategoryId: 'food',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RuleDiagnosticsSheet(ruleService: service),
          ),
        ),
      );

      expect(find.text('Rule Overlap Diagnostics'), findsOneWidget);
      expect(find.text('INTERCEPTS & SHADOWS'), findsOneWidget);
      expect(find.text('Collision: "GrabFood"'), findsOneWidget);
      expect(
        find.text('Promote "GrabFood Delivery" Above "Grab Transport"'),
        findsOneWidget,
      );

      // Tap promote button to 1-tap fix
      await tester.tap(find.text('Promote "GrabFood Delivery" Above "Grab Transport"'));
      await tester.pumpAndSettle();

      // Conflict should now be resolved, showing clean state!
      expect(find.text('Zero Rule Conflicts Detected!'), findsOneWidget);
    });

    testWidgets('AutoCategorizationRulesScreen displays diagnostic badge and alert banner', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final service = AutoCategorizationRuleService();
      await service.resetToDefaults();

      await service.addRule(
        AutoCategorizationRule(
          id: 'scr_grab',
          name: 'Grab Transport',
          pattern: 'Grab',
          priority: 10,
          targetCategoryId: 'transport',
        ),
      );
      await service.addRule(
        AutoCategorizationRule(
          id: 'scr_grabfood',
          name: 'GrabFood Delivery',
          pattern: 'GrabFood',
          priority: 20,
          targetCategoryId: 'food',
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: AutoCategorizationRulesScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Check diagnostic alert banner rendered
      expect(find.text('Rule Shadowing Detected'), findsOneWidget);
      expect(find.text('Review & 1-Tap Fix'), findsOneWidget);

      // Check shadowed badge on rule item card
      expect(find.text('Shadowed by "Grab Transport"'), findsOneWidget);
    });
  });
}
