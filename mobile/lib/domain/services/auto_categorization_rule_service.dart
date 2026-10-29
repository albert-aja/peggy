import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/models/auto_categorization_rule.dart';
import 'package:peggy/data/models/rule_diagnostic_issue.dart';

/// Central service engine managing user-defined custom auto-categorization rules.
class AutoCategorizationRuleService extends ChangeNotifier {
  static final AutoCategorizationRuleService _instance =
      AutoCategorizationRuleService._internal();

  factory AutoCategorizationRuleService() => _instance;

  AutoCategorizationRuleService._internal();

  static const String _storagePrefix =
      'peggy_custom_auto_categorization_rules';

  String? _userScope;
  final List<AutoCategorizationRule> _rules = [];
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;
  List<AutoCategorizationRule> get rules => List.unmodifiable(_rules);
  List<AutoCategorizationRule> get enabledRules =>
      List.unmodifiable(_rules.where((r) => r.isEnabled));

  String get _storageKey =>
      '${_storagePrefix}_${_userScope?.trim().isNotEmpty == true ? _userScope : 'local'}';

  /// Initializes the service and loads persisted rules from SharedPreferences.
  Future<void> initialize({String? userScope}) async {
    _userScope = userScope;
    await loadRules();
    _isInitialized = true;
    notifyListeners();
  }

  /// Loads rules from local device storage or seeds defaults if empty.
  Future<void> loadRules() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_storageKey);

      _rules.clear();
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final decoded = jsonDecode(jsonStr);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map<String, dynamic>) {
              _rules.add(AutoCategorizationRule.fromJson(item));
            }
          }
        }
      }

      // If no rules exist, initialize with default curated starter rules
      if (_rules.isEmpty) {
        _rules.addAll(_buildDefaultStarterRules());
        await _persistRules();
      } else {
        _sortRules();
      }
    } catch (e) {
      debugPrint('Error loading auto-categorization rules: $e');
      if (_rules.isEmpty) {
        _rules.addAll(_buildDefaultStarterRules());
      }
    }
    notifyListeners();
  }

  /// Sorts rules by ascending priority order.
  void _sortRules() {
    _rules.sort((a, b) => a.priority.compareTo(b.priority));
  }

  /// Persists the current rules list to SharedPreferences.
  Future<bool> _persistRules() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = jsonEncode(_rules.map((r) => r.toJson()).toList());
      return await prefs.setString(_storageKey, raw);
    } catch (e) {
      debugPrint('Error persisting auto-categorization rules: $e');
      return false;
    }
  }

  /// Evaluates an input merchant text against enabled rules in priority order.
  AutoCategorizationResult? match(
    String text, {
    double? amount,
    String? transactionType,
  }) {
    if (text.trim().isEmpty) return null;

    for (int i = 0; i < _rules.length; i++) {
      final rule = _rules[i];
      if (!rule.isEnabled) continue;

      if (rule.matches(text, amount: amount, transactionType: transactionType)) {
        // Track hit count and update match timestamp asynchronously
        final updatedRule = rule.copyWith(
          matchCount: rule.matchCount + 1,
          lastMatchedAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        _rules[i] = updatedRule;
        _persistRules();

        return AutoCategorizationResult(
          rule: updatedRule,
          targetCategoryId: updatedRule.targetCategoryId,
          targetSubcategoryId: updatedRule.targetSubcategoryId,
          targetEssentiality: updatedRule.targetEssentiality,
          targetTags: updatedRule.targetTags,
          targetPocketId: updatedRule.targetPocketId,
          matchedText: text.trim(),
        );
      }
    }

    return null;
  }

  /// Adds a new user-defined rule.
  Future<void> addRule(AutoCategorizationRule rule) async {
    _rules.add(rule);
    _sortRules();
    await _persistRules();
    notifyListeners();
  }

  /// Updates an existing rule by ID.
  Future<void> updateRule(AutoCategorizationRule updatedRule) async {
    final idx = _rules.indexWhere((r) => r.id == updatedRule.id);
    if (idx != -1) {
      _rules[idx] = updatedRule.copyWith(updatedAt: DateTime.now());
      _sortRules();
      await _persistRules();
      notifyListeners();
    }
  }

  /// Deletes a rule by ID.
  Future<void> deleteRule(String ruleId) async {
    _rules.removeWhere((r) => r.id == ruleId);
    await _persistRules();
    notifyListeners();
  }

  /// Toggles rule active status.
  Future<void> toggleRule(String ruleId, bool isEnabled) async {
    final idx = _rules.indexWhere((r) => r.id == ruleId);
    if (idx != -1) {
      _rules[idx] = _rules[idx].copyWith(
        isEnabled: isEnabled,
        updatedAt: DateTime.now(),
      );
      await _persistRules();
      notifyListeners();
    }
  }

  /// Reorders rules and recalibrates priority values.
  Future<void> reorderRules(int oldIndex, int newIndex) async {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final item = _rules.removeAt(oldIndex);
    _rules.insert(newIndex, item);

    // Re-index priorities sequentially in steps of 10
    for (int i = 0; i < _rules.length; i++) {
      _rules[i] = _rules[i].copyWith(priority: (i + 1) * 10);
    }

    await _persistRules();
    notifyListeners();
  }

  /// Evaluates static diagnostic lint for rule shadowing and pattern overlap conflicts.
  List<RuleLintIssue> runDiagnosticLint() {
    return RuleShadowingLinter.analyze(_rules);
  }

  /// Swaps the priority order between two rules.
  Future<void> swapRulePriorities(String ruleIdA, String ruleIdB) async {
    final idxA = _rules.indexWhere((r) => r.id == ruleIdA);
    final idxB = _rules.indexWhere((r) => r.id == ruleIdB);
    if (idxA == -1 || idxB == -1 || idxA == idxB) return;

    final temp = _rules[idxA];
    _rules[idxA] = _rules[idxB];
    _rules[idxB] = temp;

    // Recalibrate sequential priorities
    for (int i = 0; i < _rules.length; i++) {
      _rules[i] = _rules[i].copyWith(priority: (i + 1) * 10);
    }

    await _persistRules();
    notifyListeners();
  }

  /// Applies 1-tap auto-fix by promoting the shadowed specific rule above the broad rule.
  Future<bool> applyLintAutoFix(RuleLintIssue issue) async {
    final higherIdx =
        _rules.indexWhere((r) => r.id == issue.higherPriorityRule.id);
    final shadowedIdx =
        _rules.indexWhere((r) => r.id == issue.shadowedRule.id);

    if (higherIdx == -1 || shadowedIdx == -1 || shadowedIdx <= higherIdx) {
      return false;
    }

    // Move shadowed rule immediately before the higher-priority rule
    final item = _rules.removeAt(shadowedIdx);
    _rules.insert(higherIdx, item);

    // Recalibrate sequential priorities in steps of 10
    for (int i = 0; i < _rules.length; i++) {
      _rules[i] = _rules[i].copyWith(priority: (i + 1) * 10);
    }

    await _persistRules();
    notifyListeners();
    return true;
  }

  /// Automatically resolves all fixable rule shadowing conflicts.
  Future<int> resolveAllLintAutoFixes() async {
    int fixedCount = 0;
    int iterations = 0;

    while (iterations < 50) {
      iterations++;
      final issues = runDiagnosticLint();
      final fixable = issues.where((iss) => iss.canAutoFix).toList();
      if (fixable.isEmpty) break;

      final success = await applyLintAutoFix(fixable.first);
      if (success) {
        fixedCount++;
      } else {
        break;
      }
    }

    return fixedCount;
  }

  /// Resets rules back to default curated templates.
  Future<void> resetToDefaults() async {
    _rules.clear();
    _rules.addAll(_buildDefaultStarterRules());
    await _persistRules();
    notifyListeners();
  }

  /// Exports rules as formatted JSON string.
  String exportRulesJson() {
    return const JsonEncoder.withIndent('  ')
        .convert(_rules.map((r) => r.toJson()).toList());
  }

  /// Imports rules from JSON string.
  Future<int> importRulesJson(String jsonStr) async {
    try {
      final decoded = jsonDecode(jsonStr);
      if (decoded is! List) return 0;

      int importedCount = 0;
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          final rule = AutoCategorizationRule.fromJson(item);
          final existingIdx = _rules.indexWhere((r) => r.id == rule.id);
          if (existingIdx != -1) {
            _rules[existingIdx] = rule;
          } else {
            _rules.add(rule);
          }
          importedCount++;
        }
      }

      _sortRules();
      await _persistRules();
      notifyListeners();
      return importedCount;
    } catch (e) {
      debugPrint('Failed to import rules: $e');
      return 0;
    }
  }

  /// Tests a pattern against sample text in isolation (for sandbox interactive simulator).
  ({bool isMatch, String? error, String? matchedSubstring}) testPattern({
    required String pattern,
    required RulePatternType patternType,
    required String sampleText,
    bool caseSensitive = false,
  }) {
    final trimmedPattern = pattern.trim();
    if (trimmedPattern.isEmpty) {
      return (isMatch: false, error: 'Pattern cannot be empty', matchedSubstring: null);
    }
    if (sampleText.trim().isEmpty) {
      return (isMatch: false, error: null, matchedSubstring: null);
    }

    try {
      final mockRule = AutoCategorizationRule(
        id: 'test_probe',
        name: 'Test Probe',
        patternType: patternType,
        pattern: trimmedPattern,
        caseSensitive: caseSensitive,
        targetCategoryId: 'utilities',
      );

      final valErr = mockRule.validatePattern();
      if (valErr != null) {
        return (isMatch: false, error: valErr, matchedSubstring: null);
      }

      final isMatched = mockRule.matches(sampleText);
      String? matchedSub;
      if (isMatched && patternType == RulePatternType.regex) {
        final match = RegExp(trimmedPattern, caseSensitive: caseSensitive)
            .firstMatch(sampleText);
        matchedSub = match?.group(0);
      } else if (isMatched) {
        matchedSub = trimmedPattern;
      }

      return (isMatch: isMatched, error: null, matchedSubstring: matchedSub);
    } catch (e) {
      return (isMatch: false, error: e.toString(), matchedSubstring: null);
    }
  }

  /// Default starter rules tailored for Indonesian & global everyday expenses.
  static List<AutoCategorizationRule> _buildDefaultStarterRules() {
    final now = DateTime.now();
    return [
      AutoCategorizationRule(
        id: 'default_rule_pln_token',
        name: 'PLN Electricity & Token',
        patternType: RulePatternType.regex,
        pattern: r'PLN|Token|Listrik',
        caseSensitive: false,
        targetCategoryId: 'utilities',
        targetSubcategoryId: 'util_elec',
        targetEssentiality: RuleEssentiality.needs,
        targetTags: const ['bills'],
        priority: 10,
        isEnabled: true,
        createdAt: now,
        updatedAt: now,
      ),
      AutoCategorizationRule(
        id: 'default_rule_groceries',
        name: 'Indomaret & Alfamart Groceries',
        patternType: RulePatternType.regex,
        pattern: r'indomaret|alfamart|superindo|hypermart',
        caseSensitive: false,
        targetCategoryId: 'food',
        targetSubcategoryId: 'food_groceries',
        targetEssentiality: RuleEssentiality.needs,
        priority: 20,
        isEnabled: true,
        createdAt: now,
        updatedAt: now,
      ),
      AutoCategorizationRule(
        id: 'default_rule_transport',
        name: 'Grab & Gojek Transport',
        patternType: RulePatternType.regex,
        pattern: r'grab|gojek|maxim|indriver',
        caseSensitive: false,
        targetCategoryId: 'transport',
        targetSubcategoryId: 'trans_taxi',
        targetEssentiality: RuleEssentiality.needs,
        priority: 30,
        isEnabled: true,
        createdAt: now,
        updatedAt: now,
      ),
      AutoCategorizationRule(
        id: 'default_rule_entertainment',
        name: 'Netflix & Spotify Subscriptions',
        patternType: RulePatternType.regex,
        pattern: r'netflix|spotify|disney\+|youtube premium',
        caseSensitive: false,
        targetCategoryId: 'entertainment',
        targetSubcategoryId: 'ent_stream',
        targetEssentiality: RuleEssentiality.wants,
        targetTags: const ['subscription'],
        priority: 40,
        isEnabled: true,
        createdAt: now,
        updatedAt: now,
      ),
      AutoCategorizationRule(
        id: 'default_rule_health',
        name: 'Apotek & Pharmacy Care',
        patternType: RulePatternType.regex,
        pattern: r'apotek|kimia farma|halodoc|k24|alodokter',
        caseSensitive: false,
        targetCategoryId: 'health',
        targetSubcategoryId: 'hlth_meds',
        targetEssentiality: RuleEssentiality.needs,
        priority: 50,
        isEnabled: true,
        createdAt: now,
        updatedAt: now,
      ),
    ];
  }
}
