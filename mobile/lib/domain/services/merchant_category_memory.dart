import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/domain/models/preference_memory.dart';

/// Device-local frequency model for explicit merchant category corrections.
class MerchantCategoryMemory implements PreferenceMemory {
  static const String _storagePrefix = 'merchant_category_memory_v1';
  static const int _maxMerchants = 100;

  final String? userScope;
  final DateTime Function() _clock;
  final Map<String, _MerchantCategoryStats> _entries = {};

  MerchantCategoryMemory({this.userScope, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  String get _storageKey =>
      '${_storagePrefix}_${userScope?.trim().isNotEmpty == true ? userScope : 'local'}';

  String get _decayKey => '${_storageKey}_decay';

  Future<bool> isDecayEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(_decayKey) ?? false;

  Future<void> setDecayEnabled(bool enabled) async {
    if (!await (await SharedPreferences.getInstance()).setBool(
      _decayKey,
      enabled,
    )) {
      throw StateError('Failed to save local category decay setting');
    }
  }

  static String normalizeMerchant(String merchant) => merchant
      .toLowerCase()
      .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    final serialized = preferences.getString(_storageKey);
    final loadedEntries = <String, _MerchantCategoryStats>{};
    if (serialized != null && serialized.isNotEmpty) {
      final decoded = jsonDecode(serialized);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException(
          'Merchant category memory is not an object',
        );
      }
      for (final entry in decoded.entries) {
        final value = entry.value;
        if (value is! Map<String, dynamic>) {
          throw const FormatException('Invalid merchant category memory entry');
        }
        final countsValue = value['counts'];
        if (countsValue is! Map<String, dynamic>) {
          throw const FormatException('Invalid merchant category counts');
        }
        final counts = <String, int>{};
        for (final countEntry in countsValue.entries) {
          final count = countEntry.value;
          if (count is! int || count < 1) {
            throw const FormatException('Invalid merchant category count');
          }
          counts[countEntry.key] = count;
        }
        final categoryLastUsedValue = value['categoryLastUsed'];
        final lastUsed = value['lastUsed'];
        if (categoryLastUsedValue is! Map<String, dynamic>) {
          throw const FormatException('Invalid merchant category recency');
        }
        final categoryLastUsed = <String, int>{};
        for (final categoryEntry in categoryLastUsedValue.entries) {
          final categoryTimestamp = categoryEntry.value;
          if (categoryTimestamp is! int || categoryTimestamp < 1) {
            throw const FormatException('Invalid merchant category recency');
          }
          categoryLastUsed[categoryEntry.key] = categoryTimestamp;
        }
        if (counts.isEmpty ||
            lastUsed is! int ||
            lastUsed < 1 ||
            categoryLastUsed.keys
                .toSet()
                .difference(counts.keys.toSet())
                .isNotEmpty ||
            counts.keys
                .toSet()
                .difference(categoryLastUsed.keys.toSet())
                .isNotEmpty) {
          throw const FormatException('Invalid merchant category preference');
        }
        loadedEntries[entry.key] = _MerchantCategoryStats(
          counts: counts,
          categoryLastUsed: categoryLastUsed,
          lastUsed: lastUsed,
          decayedWeights: _readWeights(value['decayedWeights'], counts),
        );
      }
    }
    _entries
      ..clear()
      ..addAll(loadedEntries);
  }

  Future<void> forgetMerchant(String merchant) async {
    final key = normalizeMerchant(merchant);
    if (key.isEmpty) {
      throw ArgumentError('Merchant must not be empty');
    }
    await load();
    _entries.remove(key);
    await _persist();
  }

  Future<
    List<
      ({
        String merchant,
        String value,
        int count,
        double decayedWeight,
        int lastUsed,
      })
    >
  >
  exportLegacyEvidence() async {
    await load();
    return [
      for (final entry in _entries.entries)
        for (final category in entry.value.counts.keys)
          (
            merchant: entry.key,
            value: category,
            count: entry.value.counts[category]!,
            decayedWeight: entry.value.decayedWeights[category]!,
            lastUsed: entry.value.categoryLastUsed[category]!,
          ),
    ];
  }

  @override
  Future<void> forget(String scopeKey) => forgetMerchant(scopeKey);

  /// Clears only this profile's learning data, including malformed records.
  @override
  Future<void> reset() async {
    final preferences = await SharedPreferences.getInstance();
    if (!await preferences.remove(_storageKey)) {
      throw StateError('Failed to clear merchant category memory locally');
    }
    _entries.clear();
  }

  Future<String?> preferredCategoryFor(String merchant) async {
    final suggestion = await suggest(merchant);
    return suggestion?.isEligible == true ? suggestion!.valueId : null;
  }

  @override
  Future<PreferenceSuggestion?> suggest(
    String scopeKey, {
    Set<String>? eligibleValues,
  }) async {
    await load();
    final key = normalizeMerchant(scopeKey);
    final stats = _entries[key];
    if (stats == null) return null;
    final decayEnabled = await isDecayEnabled();
    final now = _clock();
    return PreferenceScorer.score(
      weights: {
        for (final category in stats.counts.keys)
          category: decayEnabled
              ? PreferenceScorer.decayedWeight(
                  stats.decayedWeights[category]!,
                  DateTime.fromMillisecondsSinceEpoch(
                    stats.categoryLastUsed[category]!,
                  ),
                  now,
                )
              : stats.counts[category]!.toDouble(),
      },
      lastUsed: stats.categoryLastUsed,
      eligibleValues: eligibleValues,
    );
  }

  @override
  Future<void> recordFeedback({
    required String scopeKey,
    required String valueId,
  }) => recordOverride(merchant: scopeKey, categoryId: valueId);

  Future<void> recordOverride({
    required String merchant,
    required String categoryId,
  }) async {
    await load();
    final key = normalizeMerchant(merchant);
    final category = categoryId.trim();
    if (key.isEmpty || category.isEmpty) {
      throw ArgumentError('Merchant and category must not be empty');
    }

    final previousStats = _entries[key];
    final now = _clock().millisecondsSinceEpoch;
    final lastUsed = previousStats == null || now > previousStats.lastUsed
        ? now
        : previousStats.lastUsed + 1;
    final stats = _entries.putIfAbsent(
      key,
      () => _MerchantCategoryStats(
        counts: {},
        categoryLastUsed: {},
        decayedWeights: {},
        lastUsed: lastUsed,
      ),
    );
    final previousWeight = stats.decayedWeights[category];
    stats.decayedWeights[category] = previousWeight == null
        ? 1
        : PreferenceScorer.decayedWeight(
                previousWeight,
                DateTime.fromMillisecondsSinceEpoch(
                  stats.categoryLastUsed[category]!,
                ),
                DateTime.fromMillisecondsSinceEpoch(lastUsed),
              ) +
              1;
    stats.counts.update(category, (count) => count + 1, ifAbsent: () => 1);
    stats.categoryLastUsed[category] = lastUsed;
    stats.lastUsed = lastUsed;

    if (_entries.length > _maxMerchants) {
      final oldest = _entries.entries.toList()
        ..sort(
          (left, right) => left.value.lastUsed.compareTo(right.value.lastUsed),
        );
      for (final entry in oldest.take(_entries.length - _maxMerchants)) {
        _entries.remove(entry.key);
      }
    }

    await _persist();
  }

  Future<void> _persist() async {
    final serialized = jsonEncode({
      for (final entry in _entries.entries)
        entry.key: {
          'counts': entry.value.counts,
          'categoryLastUsed': entry.value.categoryLastUsed,
          'decayedWeights': entry.value.decayedWeights,
          'lastUsed': entry.value.lastUsed,
        },
    });
    final saved = await (await SharedPreferences.getInstance()).setString(
      _storageKey,
      serialized,
    );
    if (!saved) {
      throw StateError('Failed to persist merchant category memory locally');
    }
  }

  Map<String, double> _readWeights(dynamic value, Map<String, int> counts) {
    // Legacy counts have no event history: anchor their aggregate at last use.
    if (value == null) {
      return counts.map((key, count) => MapEntry(key, count.toDouble()));
    }
    if (value is! Map<String, dynamic> ||
        value.length != counts.length ||
        !counts.keys.every(value.containsKey)) {
      throw const FormatException('Invalid decayed merchant category weights');
    }
    return value.map((key, weight) {
      if (weight is! num || !weight.isFinite || weight <= 0) {
        throw const FormatException('Invalid decayed merchant category weight');
      }
      return MapEntry(key, weight.toDouble());
    });
  }
}

class _MerchantCategoryStats {
  final Map<String, int> counts;
  final Map<String, int> categoryLastUsed;
  final Map<String, double> decayedWeights;
  int lastUsed;

  _MerchantCategoryStats({
    required this.counts,
    required this.categoryLastUsed,
    required this.decayedWeights,
    required this.lastUsed,
  });
}
