import 'dart:convert';

/// Pattern evaluation strategy for custom categorization rules.
enum RulePatternType {
  contains,
  regex,
  exact,
  startsWith,
  endsWith,
}

extension RulePatternTypeExtension on RulePatternType {
  String get label {
    switch (this) {
      case RulePatternType.contains:
        return 'Contains Keyword(s)';
      case RulePatternType.regex:
        return 'Regular Expression (Regex)';
      case RulePatternType.exact:
        return 'Exact Match';
      case RulePatternType.startsWith:
        return 'Starts With';
      case RulePatternType.endsWith:
        return 'Ends With';
    }
  }

  String get shortLabel {
    switch (this) {
      case RulePatternType.contains:
        return 'CONTAINS';
      case RulePatternType.regex:
        return 'REGEX';
      case RulePatternType.exact:
        return 'EXACT';
      case RulePatternType.startsWith:
        return 'STARTS';
      case RulePatternType.endsWith:
        return 'ENDS';
    }
  }
}

/// Budgeting essentiality classification for financial tracking.
enum RuleEssentiality {
  needs,
  wants,
  unspecified,
}

extension RuleEssentialityExtension on RuleEssentiality {
  String get label {
    switch (this) {
      case RuleEssentiality.needs:
        return 'Needs (Essential)';
      case RuleEssentiality.wants:
        return 'Wants (Discretionary)';
      case RuleEssentiality.unspecified:
        return 'Inherit / Default';
    }
  }

  bool? get isEssential {
    switch (this) {
      case RuleEssentiality.needs:
        return true;
      case RuleEssentiality.wants:
        return false;
      case RuleEssentiality.unspecified:
        return null;
    }
  }
}

/// User-defined rule for automated transaction categorization and tagging.
class AutoCategorizationRule {
  final String id;
  final String name;
  final RulePatternType patternType;
  final String pattern;
  final bool caseSensitive;
  final String targetCategoryId;
  final String? targetSubcategoryId;
  final RuleEssentiality targetEssentiality;
  final List<String> targetTags;
  final int? targetPocketId;
  final double? minAmount;
  final double? maxAmount;
  final int priority; // Lower number evaluates first
  final bool isEnabled;
  final int matchCount;
  final DateTime? lastMatchedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  AutoCategorizationRule({
    required this.id,
    required this.name,
    this.patternType = RulePatternType.contains,
    required this.pattern,
    this.caseSensitive = false,
    required this.targetCategoryId,
    this.targetSubcategoryId,
    this.targetEssentiality = RuleEssentiality.unspecified,
    this.targetTags = const [],
    this.targetPocketId,
    this.minAmount,
    this.maxAmount,
    this.priority = 0,
    this.isEnabled = true,
    this.matchCount = 0,
    this.lastMatchedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  /// Validate regular expression pattern syntax if applicable.
  String? validatePattern() {
    final trimmed = pattern.trim();
    if (trimmed.isEmpty) return 'Pattern cannot be empty';
    if (patternType == RulePatternType.regex) {
      try {
        RegExp(trimmed, caseSensitive: caseSensitive);
      } on FormatException catch (e) {
        return 'Invalid regex: ${e.message}';
      } catch (e) {
        return 'Invalid regular expression';
      }
    }
    return null;
  }

  /// Evaluates whether an input merchant string or note satisfies this rule.
  bool matches(String text, {double? amount, String? transactionType}) {
    if (!isEnabled) return false;
    final candidate = text.trim();
    if (candidate.isEmpty) return false;

    // Optional amount boundaries check
    if (amount != null) {
      if (minAmount != null && amount < minAmount!) return false;
      if (maxAmount != null && amount > maxAmount!) return false;
    }

    try {
      switch (patternType) {
        case RulePatternType.contains:
          return _matchesContains(candidate);
        case RulePatternType.regex:
          return _matchesRegex(candidate);
        case RulePatternType.exact:
          return _matchesExact(candidate);
        case RulePatternType.startsWith:
          return _matchesStartsWith(candidate);
        case RulePatternType.endsWith:
          return _matchesEndsWith(candidate);
      }
    } catch (_) {
      // Fail-safe against unforeseen matching exceptions
      return false;
    }
  }

  bool _matchesContains(String text) {
    // Supports comma or pipe separated tokens: e.g. "PLN, Token" or "PLN|Token"
    final rawTokens = pattern.contains('|')
        ? pattern.split('|')
        : pattern.contains(',')
            ? pattern.split(',')
            : [pattern];

    final haystack = caseSensitive ? text : text.toLowerCase();
    for (final raw in rawTokens) {
      final token = raw.trim();
      if (token.isEmpty) continue;
      final needle = caseSensitive ? token : token.toLowerCase();
      if (haystack.contains(needle)) {
        return true;
      }
    }
    return false;
  }

  bool _matchesRegex(String text) {
    final trimmedPattern = pattern.trim();
    if (trimmedPattern.isEmpty) return false;
    final reg = RegExp(trimmedPattern, caseSensitive: caseSensitive);
    return reg.hasMatch(text);
  }

  bool _matchesExact(String text) {
    if (caseSensitive) {
      return text.trim() == pattern.trim();
    }
    return text.trim().toLowerCase() == pattern.trim().toLowerCase();
  }

  bool _matchesStartsWith(String text) {
    final trimmedPattern = pattern.trim();
    if (caseSensitive) {
      return text.trim().startsWith(trimmedPattern);
    }
    return text.trim().toLowerCase().startsWith(trimmedPattern.toLowerCase());
  }

  bool _matchesEndsWith(String text) {
    final trimmedPattern = pattern.trim();
    if (caseSensitive) {
      return text.trim().endsWith(trimmedPattern);
    }
    return text.trim().toLowerCase().endsWith(trimmedPattern.toLowerCase());
  }

  AutoCategorizationRule copyWith({
    String? id,
    String? name,
    RulePatternType? patternType,
    String? pattern,
    bool? caseSensitive,
    String? targetCategoryId,
    String? targetSubcategoryId,
    RuleEssentiality? targetEssentiality,
    List<String>? targetTags,
    int? targetPocketId,
    double? minAmount,
    double? maxAmount,
    int? priority,
    bool? isEnabled,
    int? matchCount,
    DateTime? lastMatchedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AutoCategorizationRule(
      id: id ?? this.id,
      name: name ?? this.name,
      patternType: patternType ?? this.patternType,
      pattern: pattern ?? this.pattern,
      caseSensitive: caseSensitive ?? this.caseSensitive,
      targetCategoryId: targetCategoryId ?? this.targetCategoryId,
      targetSubcategoryId: targetSubcategoryId ?? this.targetSubcategoryId,
      targetEssentiality: targetEssentiality ?? this.targetEssentiality,
      targetTags: targetTags ?? this.targetTags,
      targetPocketId: targetPocketId ?? this.targetPocketId,
      minAmount: minAmount ?? this.minAmount,
      maxAmount: maxAmount ?? this.maxAmount,
      priority: priority ?? this.priority,
      isEnabled: isEnabled ?? this.isEnabled,
      matchCount: matchCount ?? this.matchCount,
      lastMatchedAt: lastMatchedAt ?? this.lastMatchedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'patternType': patternType.name,
      'pattern': pattern,
      'caseSensitive': caseSensitive,
      'targetCategoryId': targetCategoryId,
      'targetSubcategoryId': targetSubcategoryId,
      'targetEssentiality': targetEssentiality.name,
      'targetTags': targetTags,
      'targetPocketId': targetPocketId,
      'minAmount': minAmount,
      'maxAmount': maxAmount,
      'priority': priority,
      'isEnabled': isEnabled,
      'matchCount': matchCount,
      'lastMatchedAt': lastMatchedAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory AutoCategorizationRule.fromJson(Map<String, dynamic> json) {
    return AutoCategorizationRule(
      id: json['id'] as String,
      name: json['name'] as String,
      patternType: RulePatternType.values.firstWhere(
        (e) => e.name == json['patternType'],
        orElse: () => RulePatternType.contains,
      ),
      pattern: json['pattern'] as String? ?? '',
      caseSensitive: json['caseSensitive'] as bool? ?? false,
      targetCategoryId: json['targetCategoryId'] as String? ?? 'utilities',
      targetSubcategoryId: json['targetSubcategoryId'] as String?,
      targetEssentiality: RuleEssentiality.values.firstWhere(
        (e) => e.name == json['targetEssentiality'],
        orElse: () => RuleEssentiality.unspecified,
      ),
      targetTags: (json['targetTags'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      targetPocketId: json['targetPocketId'] as int?,
      minAmount: (json['minAmount'] as num?)?.toDouble(),
      maxAmount: (json['maxAmount'] as num?)?.toDouble(),
      priority: json['priority'] as int? ?? 0,
      isEnabled: json['isEnabled'] as bool? ?? true,
      matchCount: json['matchCount'] as int? ?? 0,
      lastMatchedAt: json['lastMatchedAt'] != null
          ? DateTime.tryParse(json['lastMatchedAt'] as String)
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

/// Result of evaluating an input against the auto-categorization rule chain.
class AutoCategorizationResult {
  final AutoCategorizationRule rule;
  final String targetCategoryId;
  final String? targetSubcategoryId;
  final RuleEssentiality targetEssentiality;
  final List<String> targetTags;
  final int? targetPocketId;
  final String matchedText;

  const AutoCategorizationResult({
    required this.rule,
    required this.targetCategoryId,
    this.targetSubcategoryId,
    required this.targetEssentiality,
    this.targetTags = const [],
    this.targetPocketId,
    required this.matchedText,
  });

  bool get isNeeds => targetEssentiality == RuleEssentiality.needs;
  bool get isWants => targetEssentiality == RuleEssentiality.wants;
}
