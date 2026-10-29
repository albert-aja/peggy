import 'dart:convert';
import 'package:peggy/data/models/auto_categorization_rule.dart';
import 'package:peggy/domain/services/smart_merchant_normalizer.dart';

/// Heuristic pattern miner utility that extracts clean keywords and regex
/// from noisy merchant strings (e.g. statement strings, QRIS payloads, card slips).
class HeuristicPatternExtractor {
  static final RegExp _transactionNoisePrefix = RegExp(
    r'^(?:qris\s*[-*\/]?\s*|trsf\s*[-*\/]?\s*|transfer\s*[-*\/]?\s*|m-bca\s*|bca\s*|bi-fast\s*|llg\s*|rtgs\s*|edc\s*|pos\s*|pt\.?\s+|cv\.?\s+|ud\.?\s+|gopay\s*[*]?\s*|ovo\s*[*]?\s*|dana\s*[*]?\s*|shopeepay\s*[*]?\s*|spay\s*[*]?\s*)',
    caseSensitive: false,
  );

  static final RegExp _terminalNoiseSuffix = RegExp(
    r'(?:\s*[-#]?\s*\d+|\s+cabang\b.*|\s+cab\.?\b.*|\s+indonesia\b|\.com\b|\.id\b|\.co\.id\b)',
    caseSensitive: false,
  );

  /// Cleans raw merchant text using Peggy's SmartMerchantNormalizer with heuristic fallback.
  static String extractCleanBrand(String rawMerchant) {
    final trimmed = rawMerchant.trim();
    if (trimmed.isEmpty) return 'Merchant';

    // Try SmartMerchantNormalizer first for curated brands and noise stripping
    final normResult = SmartMerchantNormalizer.normalize(trimmed);
    if (normResult.matchedBrand != null && normResult.matchedBrand!.isNotEmpty) {
      return normResult.matchedBrand!;
    }

    var cleaned = normResult.cleanName;
    cleaned = cleaned.replaceFirst(_transactionNoisePrefix, '').trim();
    cleaned = cleaned.replaceAll(_terminalNoiseSuffix, '').trim();
    if (cleaned.isEmpty) {
      cleaned = trimmed;
    }
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ');
    return _toTitleCase(cleaned);
  }

  /// Extracts the most salient keyword for a `contains` pattern.
  static String extractKeyword(String rawMerchant) {
    final clean = extractCleanBrand(rawMerchant);
    final words = clean.split(' ').where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return rawMerchant.trim();
    if (words.length <= 2) return words.join(' ');

    const genericPrefixes = {
      'kopi',
      'warung',
      'toko',
      'cafe',
      'café',
      'kedai',
      'rm',
      'mie',
      'bakso',
      'soto',
      'ayam',
    };

    if (genericPrefixes.contains(words.first.toLowerCase())) {
      return words.take(2).join(' ');
    }

    if (words.first.length >= 4) {
      return words.first;
    }
    return words.take(2).join(' ');
  }

  /// Generates a regex pattern with word boundaries. Case sensitivity is handled
  /// by the rule's `caseSensitive` attribute in AutoCategorizationRule.
  static String extractRegex(String rawMerchant) {
    final keyword = extractKeyword(rawMerchant);
    final escaped = RegExp.escape(keyword);
    return r'\b' + escaped + r'\b';
  }

  static String _toTitleCase(String text) {
    if (text.isEmpty) return text;
    return text.split(' ').map((word) {
      if (word.isEmpty) return word;
      if (word.length <= 4 &&
          word == word.toUpperCase() &&
          RegExp(r'^[A-Z0-9]+$').hasMatch(word)) {
        return word; // Preserve uppercase acronyms like PLN, BCA, MRT
      }
      return word[0].toUpperCase() +
          (word.length > 1 ? word.substring(1).toLowerCase() : '');
    }).join(' ');
  }
}

/// Represents a persistent historical record of manual user category corrections for a merchant.
class MerchantReclassificationRecord {
  final String merchant;
  final String normalizedMerchant;
  final String targetCategoryId;
  final int count;
  final DateTime firstObservedAt;
  final DateTime lastObservedAt;
  final bool dismissed;
  final DateTime? dismissedAt;
  final String? convertedRuleId;
  final DateTime? convertedAt;

  const MerchantReclassificationRecord({
    required this.merchant,
    required this.normalizedMerchant,
    required this.targetCategoryId,
    required this.count,
    required this.firstObservedAt,
    required this.lastObservedAt,
    this.dismissed = false,
    this.dismissedAt,
    this.convertedRuleId,
    this.convertedAt,
  });

  MerchantReclassificationRecord copyWith({
    String? merchant,
    String? normalizedMerchant,
    String? targetCategoryId,
    int? count,
    DateTime? firstObservedAt,
    DateTime? lastObservedAt,
    bool? dismissed,
    DateTime? dismissedAt,
    String? convertedRuleId,
    DateTime? convertedAt,
  }) {
    return MerchantReclassificationRecord(
      merchant: merchant ?? this.merchant,
      normalizedMerchant: normalizedMerchant ?? this.normalizedMerchant,
      targetCategoryId: targetCategoryId ?? this.targetCategoryId,
      count: count ?? this.count,
      firstObservedAt: firstObservedAt ?? this.firstObservedAt,
      lastObservedAt: lastObservedAt ?? this.lastObservedAt,
      dismissed: dismissed ?? this.dismissed,
      dismissedAt: dismissedAt ?? this.dismissedAt,
      convertedRuleId: convertedRuleId ?? this.convertedRuleId,
      convertedAt: convertedAt ?? this.convertedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'merchant': merchant,
      'normalizedMerchant': normalizedMerchant,
      'targetCategoryId': targetCategoryId,
      'count': count,
      'firstObservedAt': firstObservedAt.toIso8601String(),
      'lastObservedAt': lastObservedAt.toIso8601String(),
      'dismissed': dismissed,
      if (dismissedAt != null) 'dismissedAt': dismissedAt!.toIso8601String(),
      if (convertedRuleId != null) 'convertedRuleId': convertedRuleId,
      if (convertedAt != null) 'convertedAt': convertedAt!.toIso8601String(),
    };
  }

  factory MerchantReclassificationRecord.fromJson(Map<String, dynamic> json) {
    return MerchantReclassificationRecord(
      merchant: json['merchant'] as String? ?? '',
      normalizedMerchant: json['normalizedMerchant'] as String? ?? '',
      targetCategoryId: json['targetCategoryId'] as String? ?? '',
      count: json['count'] as int? ?? 1,
      firstObservedAt: json['firstObservedAt'] != null
          ? DateTime.tryParse(json['firstObservedAt'] as String) ??
              DateTime.now()
          : DateTime.now(),
      lastObservedAt: json['lastObservedAt'] != null
          ? DateTime.tryParse(json['lastObservedAt'] as String) ??
              DateTime.now()
          : DateTime.now(),
      dismissed: json['dismissed'] as bool? ?? false,
      dismissedAt: json['dismissedAt'] != null
          ? DateTime.tryParse(json['dismissedAt'] as String)
          : null,
      convertedRuleId: json['convertedRuleId'] as String?,
      convertedAt: json['convertedAt'] != null
          ? DateTime.tryParse(json['convertedAt'] as String)
          : null,
    );
  }
}

/// Suggested custom auto-categorization rule mined from repeated manual user reclassifications.
class SmartRuleSuggestion {
  final String merchant;
  final String normalizedMerchant;
  final String cleanBrand;
  final String targetCategoryId;
  final int reclassificationCount;
  final String suggestedName;
  final RulePatternType suggestedPatternType;
  final String suggestedPattern;
  final String suggestedRegexPattern;
  final String suggestedExactPattern;
  final String suggestedStartsWithPattern;
  final RuleEssentiality suggestedEssentiality;
  final DateTime createdAt;

  SmartRuleSuggestion({
    required this.merchant,
    required this.normalizedMerchant,
    required this.cleanBrand,
    required this.targetCategoryId,
    required this.reclassificationCount,
    required this.suggestedName,
    this.suggestedPatternType = RulePatternType.contains,
    required this.suggestedPattern,
    required this.suggestedRegexPattern,
    required this.suggestedExactPattern,
    required this.suggestedStartsWithPattern,
    this.suggestedEssentiality = RuleEssentiality.unspecified,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Creates a suggestion by applying on-device heuristics to a reclassification record.
  factory SmartRuleSuggestion.fromRecord(MerchantReclassificationRecord record) {
    final cleanBrand = HeuristicPatternExtractor.extractCleanBrand(record.merchant);
    final keyword = HeuristicPatternExtractor.extractKeyword(record.merchant);
    final regex = HeuristicPatternExtractor.extractRegex(record.merchant);

    return SmartRuleSuggestion(
      merchant: record.merchant,
      normalizedMerchant: record.normalizedMerchant,
      cleanBrand: cleanBrand,
      targetCategoryId: record.targetCategoryId,
      reclassificationCount: record.count,
      suggestedName: 'Auto-Rule: $cleanBrand',
      suggestedPatternType: RulePatternType.contains,
      suggestedPattern: keyword,
      suggestedRegexPattern: regex,
      suggestedExactPattern: cleanBrand,
      suggestedStartsWithPattern: keyword,
      suggestedEssentiality: RuleEssentiality.unspecified,
      createdAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'merchant': merchant,
      'normalizedMerchant': normalizedMerchant,
      'cleanBrand': cleanBrand,
      'targetCategoryId': targetCategoryId,
      'reclassificationCount': reclassificationCount,
      'suggestedName': suggestedName,
      'suggestedPatternType': suggestedPatternType.name,
      'suggestedPattern': suggestedPattern,
      'suggestedRegexPattern': suggestedRegexPattern,
      'suggestedExactPattern': suggestedExactPattern,
      'suggestedStartsWithPattern': suggestedStartsWithPattern,
      'suggestedEssentiality': suggestedEssentiality.name,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory SmartRuleSuggestion.fromJson(Map<String, dynamic> json) {
    RulePatternType patternType = RulePatternType.contains;
    try {
      if (json['suggestedPatternType'] != null) {
        patternType = RulePatternType.values.byName(
          json['suggestedPatternType'] as String,
        );
      }
    } catch (_) {}

    RuleEssentiality essentiality = RuleEssentiality.unspecified;
    try {
      if (json['suggestedEssentiality'] != null) {
        essentiality = RuleEssentiality.values.byName(
          json['suggestedEssentiality'] as String,
        );
      }
    } catch (_) {}

    return SmartRuleSuggestion(
      merchant: json['merchant'] as String? ?? '',
      normalizedMerchant: json['normalizedMerchant'] as String? ?? '',
      cleanBrand: json['cleanBrand'] as String? ?? '',
      targetCategoryId: json['targetCategoryId'] as String? ?? '',
      reclassificationCount: json['reclassificationCount'] as int? ?? 3,
      suggestedName: json['suggestedName'] as String? ?? '',
      suggestedPatternType: patternType,
      suggestedPattern: json['suggestedPattern'] as String? ?? '',
      suggestedRegexPattern: json['suggestedRegexPattern'] as String? ?? '',
      suggestedExactPattern: json['suggestedExactPattern'] as String? ?? '',
      suggestedStartsWithPattern:
          json['suggestedStartsWithPattern'] as String? ?? '',
      suggestedEssentiality: essentiality,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
