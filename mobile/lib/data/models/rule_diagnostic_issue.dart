import 'package:peggy/data/models/auto_categorization_rule.dart';

/// Severity grade of a rule conflict or shadowing diagnostic.
enum RuleLintSeverity {
  error,
  warning,
  info,
}

extension RuleLintSeverityExtension on RuleLintSeverity {
  String get label {
    switch (this) {
      case RuleLintSeverity.error:
        return 'Critical Shadowing';
      case RuleLintSeverity.warning:
        return 'Conflicting Overlap';
      case RuleLintSeverity.info:
        return 'Redundant Duplicate';
    }
  }
}

/// Nature of rule pattern collision or shadowing.
enum RuleLintIssueType {
  /// Higher-priority rule completely subsumes lower-priority rule, making it dead code.
  completeShadowing,

  /// Rules overlap on certain phrases and assign different conflicting categories.
  conflictingOverlap,

  /// Duplicate pattern with identical target attributes (redundant evaluation).
  redundantDuplicate,
}

/// Represents an on-device static diagnostic finding between two rules.
class RuleLintIssue {
  final AutoCategorizationRule higherPriorityRule;
  final AutoCategorizationRule shadowedRule;
  final RuleLintIssueType issueType;
  final RuleLintSeverity severity;
  final String sampleCollisionText;
  final String explanation;
  final String recommendation;
  final bool canAutoFix;

  const RuleLintIssue({
    required this.higherPriorityRule,
    required this.shadowedRule,
    required this.issueType,
    required this.severity,
    required this.sampleCollisionText,
    required this.explanation,
    required this.recommendation,
    this.canAutoFix = true,
  });

  /// Unique key identifying this conflict pair.
  String get id => '${higherPriorityRule.id}___${shadowedRule.id}';
}

/// Static Diagnostic Analyzer detecting rule shadowing, dead rules, and pattern overlaps.
class RuleShadowingLinter {
  /// Analyzes a list of auto-categorization rules and returns all detected conflicts.
  static List<RuleLintIssue> analyze(List<AutoCategorizationRule> rules) {
    final issues = <RuleLintIssue>[];
    if (rules.length < 2) return issues;

    // Filter to enabled rules and sort by priority ascending (lower number evaluates first)
    final sorted = List<AutoCategorizationRule>.from(rules)
      ..sort((a, b) => a.priority.compareTo(b.priority));

    for (int i = 0; i < sorted.length; i++) {
      final higher = sorted[i];
      if (!higher.isEnabled) continue;

      for (int j = i + 1; j < sorted.length; j++) {
        final lower = sorted[j];
        if (!lower.isEnabled) continue;

        // Check if amount boundaries are mutually exclusive
        if (!_areAmountRangesOverlapping(higher, lower)) {
          continue;
        }

        final finding = _evaluatePair(higher, lower);
        if (finding != null) {
          issues.add(finding);
        }
      }
    }

    return issues;
  }

  /// Checks whether two rules have overlapping amount criteria.
  static bool _areAmountRangesOverlapping(
    AutoCategorizationRule a,
    AutoCategorizationRule b,
  ) {
    if (a.minAmount != null && b.maxAmount != null && a.minAmount! > b.maxAmount!) {
      return false;
    }
    if (a.maxAmount != null && b.minAmount != null && a.maxAmount! < b.minAmount!) {
      return false;
    }
    return true;
  }

  /// Evaluates two rules (where [higher] has higher or equal priority than [lower]).
  static RuleLintIssue? _evaluatePair(
    AutoCategorizationRule higher,
    AutoCategorizationRule lower,
  ) {
    final higherRawTokens = _extractRawTokens(higher.pattern);
    final lowerRawTokens = _extractRawTokens(lower.pattern);
    final higherTokens = _extractTokens(higher.pattern, higher.caseSensitive);
    final lowerTokens = _extractTokens(lower.pattern, lower.caseSensitive);

    // 1. Identical pattern check
    if (_arePatternsIdentical(higher, lower)) {
      final isSameCategory = higher.targetCategoryId == lower.targetCategoryId;
      return RuleLintIssue(
        higherPriorityRule: higher,
        shadowedRule: lower,
        issueType: isSameCategory
            ? RuleLintIssueType.redundantDuplicate
            : RuleLintIssueType.completeShadowing,
        severity: isSameCategory
            ? RuleLintSeverity.info
            : RuleLintSeverity.error,
        sampleCollisionText: higher.pattern.trim(),
        explanation: isSameCategory
            ? 'Rule "${lower.name}" has an identical pattern and category to higher-priority "${higher.name}". It is redundant and never evaluated.'
            : 'Rule "${lower.name}" has an identical pattern to "${higher.name}" but targets a different category. Because "${higher.name}" runs first, "${lower.name}" is completely dead.',
        recommendation: isSameCategory
            ? 'Delete duplicate rule "${lower.name}".'
            : 'Refine patterns or delete conflicting duplicate rule.',
        canAutoFix: false,
      );
    }

    // 2. Contains vs Contains / Exact / StartsWith / Regex
    if (higher.patternType == RulePatternType.contains) {
      for (final hToken in higherTokens) {
        if (hToken.isEmpty) continue;

        // Case A: Lower is also contains
        if (lower.patternType == RulePatternType.contains) {
          final allSubsumed = lowerTokens.isNotEmpty &&
              lowerTokens.every((lToken) => _tokenSubsumes(hToken, lToken, higher.caseSensitive, lower.caseSensitive));

          if (allSubsumed) {
            final sample = lowerRawTokens.isNotEmpty ? lowerRawTokens.first : lower.pattern;
            final isSameCat = higher.targetCategoryId == lower.targetCategoryId;
            return RuleLintIssue(
              higherPriorityRule: higher,
              shadowedRule: lower,
              issueType: RuleLintIssueType.completeShadowing,
              severity: isSameCat
                  ? RuleLintSeverity.warning
                  : RuleLintSeverity.error,
              sampleCollisionText: sample,
              explanation:
                  'Broad keyword "${higher.pattern}" in "${higher.name}" (priority ${higher.priority}) completely shadows specific rule "${lower.name}" (priority ${lower.priority}). Any transaction with "$sample" triggers "${higher.name}" first.',
              recommendation:
                  'Move specific rule "${lower.name}" above broad rule "${higher.name}".',
              canAutoFix: true,
            );
          }
        }

        // Case B: Lower is exact or startsWith or endsWith
        if (lower.patternType == RulePatternType.exact ||
            lower.patternType == RulePatternType.startsWith ||
            lower.patternType == RulePatternType.endsWith) {
          final lPattern = lower.caseSensitive ? lower.pattern : lower.pattern.toLowerCase();
          final hCheck = higher.caseSensitive ? hToken : hToken.toLowerCase();

          if (lPattern.contains(hCheck)) {
            final sample = lower.pattern;
            final isSameCat = higher.targetCategoryId == lower.targetCategoryId;
            return RuleLintIssue(
              higherPriorityRule: higher,
              shadowedRule: lower,
              issueType: RuleLintIssueType.completeShadowing,
              severity: isSameCat
                  ? RuleLintSeverity.warning
                  : RuleLintSeverity.error,
              sampleCollisionText: sample,
              explanation:
                  'Rule "${higher.name}" (${higher.patternType.shortLabel} "$hToken") shadows ${lower.patternType.shortLabel} rule "${lower.name}". Any match for "$sample" is intercepted by "${higher.name}".',
              recommendation:
                  'Move specific rule "${lower.name}" above broad rule "${higher.name}".',
              canAutoFix: true,
            );
          }
        }

        // Case C: Lower is regex
        if (lower.patternType == RulePatternType.regex) {
          // Check if lower regex sample or pattern core contains higher token
          final cleanLowerRegex = lower.pattern
              .replaceAll(RegExp(r'[\^\$\(\)\?\!\\]'), ' ')
              .trim();
          final lTokens = cleanLowerRegex.split(RegExp(r'[\s|]+')).where((w) => w.length >= 2).toList();

          if (lTokens.isNotEmpty &&
              lTokens.every((lToken) => _tokenSubsumes(hToken, lToken, higher.caseSensitive, lower.caseSensitive))) {
            final sample = lTokens.first;
            final isSameCat = higher.targetCategoryId == lower.targetCategoryId;
            return RuleLintIssue(
              higherPriorityRule: higher,
              shadowedRule: lower,
              issueType: RuleLintIssueType.completeShadowing,
              severity: isSameCat
                  ? RuleLintSeverity.warning
                  : RuleLintSeverity.error,
              sampleCollisionText: sample,
              explanation:
                  'Rule "${higher.name}" (contains: "$hToken") shadows regex rule "${lower.name}" (regex: "${lower.pattern}"). Because "$sample" satisfies both, "${lower.name}" is unreachable.',
              recommendation:
                  'Move specific regex rule "${lower.name}" above broad keyword "${higher.name}".',
              canAutoFix: true,
            );
          }
        }
      }
    }

    // 3. StartsWith vs StartsWith / Exact
    if (higher.patternType == RulePatternType.startsWith) {
      final hPrefix = higher.caseSensitive ? higher.pattern : higher.pattern.toLowerCase();
      final lText = lower.caseSensitive ? lower.pattern : lower.pattern.toLowerCase();

      if ((lower.patternType == RulePatternType.startsWith ||
              lower.patternType == RulePatternType.exact) &&
          lText.startsWith(hPrefix) &&
          lText != hPrefix) {
        return RuleLintIssue(
          higherPriorityRule: higher,
          shadowedRule: lower,
          issueType: RuleLintIssueType.completeShadowing,
          severity: higher.targetCategoryId == lower.targetCategoryId
              ? RuleLintSeverity.warning
              : RuleLintSeverity.error,
          sampleCollisionText: lower.pattern,
          explanation:
              'Prefix rule "${higher.name}" (starts: "${higher.pattern}") shadows longer prefix/exact rule "${lower.name}" (starts: "${lower.pattern}").',
          recommendation:
              'Move longer prefix rule "${lower.name}" above shorter prefix rule "${higher.name}".',
          canAutoFix: true,
        );
      }
    }

    // 4. EndsWith vs EndsWith / Exact
    if (higher.patternType == RulePatternType.endsWith) {
      final hSuffix = higher.caseSensitive ? higher.pattern : higher.pattern.toLowerCase();
      final lText = lower.caseSensitive ? lower.pattern : lower.pattern.toLowerCase();

      if ((lower.patternType == RulePatternType.endsWith ||
              lower.patternType == RulePatternType.exact) &&
          lText.endsWith(hSuffix) &&
          lText != hSuffix) {
        return RuleLintIssue(
          higherPriorityRule: higher,
          shadowedRule: lower,
          issueType: RuleLintIssueType.completeShadowing,
          severity: higher.targetCategoryId == lower.targetCategoryId
              ? RuleLintSeverity.warning
              : RuleLintSeverity.error,
          sampleCollisionText: lower.pattern,
          explanation:
              'Suffix rule "${higher.name}" (ends: "${higher.pattern}") shadows longer suffix/exact rule "${lower.name}" (ends: "${lower.pattern}").',
          recommendation:
              'Move longer suffix rule "${lower.name}" above shorter suffix rule "${higher.name}".',
          canAutoFix: true,
        );
      }
    }

    // 5. Higher is Regex wildcard catch-all
    if (higher.patternType == RulePatternType.regex) {
      final trimmed = higher.pattern.trim();
      final isCatchAll = RegExp(r'^(\.\*|\.\+|\^\.\*\$|\^\.\+\$|\\w\+)$').hasMatch(trimmed);

      if (isCatchAll) {
        return RuleLintIssue(
          higherPriorityRule: higher,
          shadowedRule: lower,
          issueType: RuleLintIssueType.completeShadowing,
          severity: RuleLintSeverity.error,
          sampleCollisionText: lower.pattern,
          explanation:
              'Wildcard regex "${higher.name}" ("$trimmed") matches all input strings, completely blocking "${lower.name}" and all subsequent rules.',
          recommendation:
              'Move catch-all wildcard regex rules to the very bottom of the priority list.',
          canAutoFix: true,
        );
      }
    }

    return null;
  }

  static bool _tokenSubsumes(
    String higherToken,
    String lowerToken,
    bool hCase,
    bool lCase,
  ) {
    final h = hCase ? higherToken : higherToken.toLowerCase();
    final l = lCase ? lowerToken : lowerToken.toLowerCase();
    return l.contains(h);
  }

  static List<String> _extractRawTokens(String pattern) {
    final raw = pattern.contains(',')
        ? pattern.split(',')
        : (pattern.contains('|') ? pattern.split('|') : [pattern]);

    return raw
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();
  }

  static List<String> _extractTokens(String pattern, bool caseSensitive) {
    final raw = pattern.contains(',')
        ? pattern.split(',')
        : (pattern.contains('|') ? pattern.split('|') : [pattern]);

    return raw
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .map((t) => caseSensitive ? t : t.toLowerCase())
        .toList();
  }

  static bool _arePatternsIdentical(
    AutoCategorizationRule a,
    AutoCategorizationRule b,
  ) {
    if (a.patternType != b.patternType) return false;
    if (a.caseSensitive != b.caseSensitive) return false;

    final aPat = a.caseSensitive ? a.pattern.trim() : a.pattern.trim().toLowerCase();
    final bPat = b.caseSensitive ? b.pattern.trim() : b.pattern.trim().toLowerCase();
    return aPat == bPat;
  }
}
