import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/models/auto_categorization_rule.dart';
import 'package:peggy/data/models/smart_rule_suggestion.dart';
import 'package:peggy/domain/services/auto_categorization_rule_service.dart';

/// Lightweight on-device pattern miner detecting when a user manually reclassifies
/// a merchant >= 3 times, suggesting custom auto-categorization rules.
class SmartRuleSuggesterService extends ChangeNotifier {
  static final SmartRuleSuggesterService _instance =
      SmartRuleSuggesterService._internal();

  factory SmartRuleSuggesterService() => _instance;

  SmartRuleSuggesterService._internal();

  static const String _storagePrefix = 'peggy_smart_rule_suggester_v1';
  static const int defaultThreshold = 3;

  String? _userScope;
  int _threshold = defaultThreshold;
  final Map<String, MerchantReclassificationRecord> _records = {};
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;
  int get threshold => _threshold;
  set threshold(int value) {
    if (value > 0) {
      _threshold = value;
      notifyListeners();
    }
  }

  Map<String, MerchantReclassificationRecord> get records =>
      Map.unmodifiable(_records);

  String get _storageKey =>
      '${_storagePrefix}_${_userScope?.trim().isNotEmpty == true ? _userScope : 'local'}';

  /// Initializes the miner and loads persisted records from SharedPreferences.
  Future<void> initialize({
    String? userScope,
    SharedPreferences? prefs,
    int? initialThreshold,
  }) async {
    _userScope = userScope;
    if (initialThreshold != null && initialThreshold > 0) {
      _threshold = initialThreshold;
    }
    await loadRecords(prefs: prefs);
    _isInitialized = true;
    notifyListeners();
  }

  /// Normalizes a merchant string into a canonical lookup key.
  static String normalizeMerchant(String merchant) {
    return merchant
        .toLowerCase()
        .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Builds a composite key representing the user's association of a merchant with a category.
  static String compositeKey(String normalizedMerchant, String targetCategoryId) {
    return '${normalizedMerchant}___$targetCategoryId';
  }

  /// Loads records from persistent device storage.
  Future<void> loadRecords({SharedPreferences? prefs}) async {
    try {
      final p = prefs ?? await SharedPreferences.getInstance();
      final jsonStr = p.getString(_storageKey);

      _records.clear();
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final decoded = jsonDecode(jsonStr);
        if (decoded is Map<String, dynamic>) {
          for (final entry in decoded.entries) {
            if (entry.value is Map<String, dynamic>) {
              _records[entry.key] = MerchantReclassificationRecord.fromJson(
                entry.value as Map<String, dynamic>,
              );
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading smart rule suggester records: $e');
    }
    notifyListeners();
  }

  /// Persists records to SharedPreferences.
  Future<bool> _persistRecords({SharedPreferences? prefs}) async {
    try {
      final p = prefs ?? await SharedPreferences.getInstance();
      final map = _records.map((k, v) => MapEntry(k, v.toJson()));
      return await p.setString(_storageKey, jsonEncode(map));
    } catch (e) {
      debugPrint('Error persisting smart rule suggester records: $e');
      return false;
    }
  }

  /// Records a manual classification/reclassification event when the user
  /// explicitly assigns a merchant to a category.
  ///
  /// Returns a [SmartRuleSuggestion] if the count reaches >= [threshold] and
  /// the merchant is not already covered by an existing rule or dismissed.
  Future<SmartRuleSuggestion?> recordManualReclassification({
    required String merchant,
    required String targetCategoryId,
    AutoCategorizationRuleService? ruleService,
    int? customThreshold,
    SharedPreferences? prefs,
  }) async {
    final trimmed = merchant.trim();
    if (trimmed.isEmpty || targetCategoryId.trim().isEmpty) return null;

    if (!_isInitialized) {
      await initialize(prefs: prefs);
    }

    final normMerchant = normalizeMerchant(trimmed);
    if (normMerchant.isEmpty) return null;

    final key = compositeKey(normMerchant, targetCategoryId);
    final now = DateTime.now();
    final effectiveThreshold = customThreshold ?? _threshold;

    final existing = _records[key];
    MerchantReclassificationRecord updated;

    if (existing != null) {
      // If already converted to an active rule, no need to suggest again
      if (existing.convertedRuleId != null) {
        return null;
      }
      // If dismissed by user, do not prompt again
      if (existing.dismissed) {
        return null;
      }

      updated = existing.copyWith(
        count: existing.count + 1,
        lastObservedAt: now,
      );
    } else {
      updated = MerchantReclassificationRecord(
        merchant: trimmed,
        normalizedMerchant: normMerchant,
        targetCategoryId: targetCategoryId,
        count: 1,
        firstObservedAt: now,
        lastObservedAt: now,
      );
    }

    _records[key] = updated;
    await _persistRecords(prefs: prefs);
    notifyListeners();

    // Check if the reclassification frequency reached the threshold
    if (updated.count >= effectiveThreshold) {
      // Verify existing rules to prevent redundant prompts
      if (ruleService != null) {
        final match = ruleService.match(trimmed);
        if (match != null && match.targetCategoryId == targetCategoryId) {
          // Existing active rule already handles this exact pairing!
          return null;
        }
      }

      return SmartRuleSuggestion.fromRecord(updated);
    }

    return null;
  }

  /// Returns all eligible suggestions that have met the threshold and have
  /// not yet been converted or dismissed.
  List<SmartRuleSuggestion> getPendingSuggestions({
    AutoCategorizationRuleService? ruleService,
  }) {
    final list = <SmartRuleSuggestion>[];

    for (final record in _records.values) {
      if (record.count >= _threshold &&
          !record.dismissed &&
          record.convertedRuleId == null) {
        // Exclude if already matched by existing active rule
        if (ruleService != null) {
          final match = ruleService.match(record.merchant);
          if (match != null &&
              match.targetCategoryId == record.targetCategoryId) {
            continue;
          }
        }
        list.add(SmartRuleSuggestion.fromRecord(record));
      }
    }

    // Sort descending by reclassification count (highest repeated patterns first)
    list.sort((a, b) => b.reclassificationCount.compareTo(a.reclassificationCount));
    return list;
  }

  /// Marks a merchant suggestion as dismissed so the user is not prompted again.
  Future<void> dismissSuggestion(
    String merchant, {
    String? targetCategoryId,
    SharedPreferences? prefs,
  }) async {
    final normMerchant = normalizeMerchant(merchant);
    bool changed = false;

    for (final entry in _records.entries) {
      final r = entry.value;
      if (r.normalizedMerchant == normMerchant) {
        if (targetCategoryId == null || r.targetCategoryId == targetCategoryId) {
          _records[entry.key] = r.copyWith(
            dismissed: true,
            dismissedAt: DateTime.now(),
          );
          changed = true;
        }
      }
    }

    if (changed) {
      await _persistRecords(prefs: prefs);
      notifyListeners();
    }
  }

  /// Marks a merchant suggestion as successfully converted into an auto-rule.
  Future<void> markConverted(
    String merchant,
    String ruleId, {
    String? targetCategoryId,
    SharedPreferences? prefs,
  }) async {
    final normMerchant = normalizeMerchant(merchant);
    bool changed = false;

    for (final entry in _records.entries) {
      final r = entry.value;
      if (r.normalizedMerchant == normMerchant) {
        if (targetCategoryId == null || r.targetCategoryId == targetCategoryId) {
          _records[entry.key] = r.copyWith(
            convertedRuleId: ruleId,
            convertedAt: DateTime.now(),
          );
          changed = true;
        }
      }
    }

    if (changed) {
      await _persistRecords(prefs: prefs);
      notifyListeners();
    }
  }

  /// Resets dismissal state if a user wants to re-enable rule suggestions for a merchant.
  Future<void> resetDismissed(
    String merchant, {
    String? targetCategoryId,
    SharedPreferences? prefs,
  }) async {
    final normMerchant = normalizeMerchant(merchant);
    bool changed = false;

    for (final entry in _records.entries) {
      final r = entry.value;
      if (r.normalizedMerchant == normMerchant) {
        if (targetCategoryId == null || r.targetCategoryId == targetCategoryId) {
          _records[entry.key] = r.copyWith(
            dismissed: false,
            dismissedAt: null,
          );
          changed = true;
        }
      }
    }

    if (changed) {
      await _persistRecords(prefs: prefs);
      notifyListeners();
    }
  }

  /// Clears all stored miner records (useful for resets or testing).
  Future<void> clearAll({SharedPreferences? prefs}) async {
    _records.clear();
    await _persistRecords(prefs: prefs);
    notifyListeners();
  }

  /// Retrieves record for a specific merchant and category pair.
  MerchantReclassificationRecord? getRecord(
    String merchant,
    String targetCategoryId,
  ) {
    final key = compositeKey(normalizeMerchant(merchant), targetCategoryId);
    return _records[key];
  }
}
