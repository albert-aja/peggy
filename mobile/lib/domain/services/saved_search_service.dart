import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/data/models/saved_search.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/transaction_search_filter.dart';

class SavedSearchService {
  static const String _storageKey = 'peggy_saved_searches';
  static final SavedSearchService _instance = SavedSearchService._internal();

  factory SavedSearchService() => _instance;
  SavedSearchService._internal();

  /// Built-in templates specifically tailored for financial management, support, and reconciliation.
  List<SavedSearch> _getBuiltInPresets() {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

    return [
      SavedSearch(
        id: 'preset_reconciliation_voided',
        name: 'Reconciliation: Voided & Disputed',
        filter: const TransactionSearchFilter(
          status: 'voided',
          sortBy: SearchSortOption.dateDesc,
        ),
        createdAt: DateTime(2026, 1, 1),
        isPreset: true,
      ),
      SavedSearch(
        id: 'preset_high_value_expenses',
        name: 'Large Expenses (> Rp 1,000,000)',
        filter: const TransactionSearchFilter(
          type: TransactionType.expense,
          minAmount: 1000000,
          sortBy: SearchSortOption.amountDesc,
        ),
        createdAt: DateTime(2026, 1, 1),
        isPreset: true,
      ),
      SavedSearch(
        id: 'preset_pending_sync',
        name: 'Pending Sync / Review',
        filter: const TransactionSearchFilter(
          status: 'pending',
          sortBy: SearchSortOption.dateDesc,
        ),
        createdAt: DateTime(2026, 1, 1),
        isPreset: true,
      ),
      SavedSearch(
        id: 'preset_month_expenses',
        name: 'This Month Expenses',
        filter: TransactionSearchFilter(
          type: TransactionType.expense,
          startDate: startOfMonth,
          endDate: endOfMonth,
          sortBy: SearchSortOption.dateDesc,
        ),
        createdAt: DateTime(2026, 1, 1),
        isPreset: true,
      ),
    ];
  }

  /// Get all saved searches, combining user-saved searches with smart presets.
  Future<List<SavedSearch>> getSavedSearches() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_storageKey);

    final userSearches = <SavedSearch>[];
    if (jsonString != null && jsonString.isNotEmpty) {
      try {
        final List<dynamic> list = jsonDecode(jsonString);
        userSearches.addAll(list.map((item) => SavedSearch.fromJson(item as Map<String, dynamic>)));
      } catch (_) {
        // Fallback on json parse errors
      }
    }

    final presets = _getBuiltInPresets();

    // Avoid duplicate IDs if already present
    final combined = <SavedSearch>[...userSearches];
    for (final preset in presets) {
      if (!combined.any((s) => s.id == preset.id)) {
        combined.add(preset);
      }
    }

    // Sort by useCount desc, then lastUsedAt desc, then createdAt desc
    combined.sort((a, b) {
      if (a.useCount != b.useCount) {
        return b.useCount.compareTo(a.useCount);
      }
      if (a.lastUsedAt != null && b.lastUsedAt != null) {
        return b.lastUsedAt!.compareTo(a.lastUsedAt!);
      }
      if (a.lastUsedAt != null) return -1;
      if (b.lastUsedAt != null) return 1;
      return b.createdAt.compareTo(a.createdAt);
    });

    return combined;
  }

  /// Save a new custom search.
  Future<SavedSearch> saveSearch({
    required String name,
    required TransactionSearchFilter filter,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final currentSearches = await _getUserSearchesOnly();

    final newSearch = SavedSearch(
      id: const Uuid().v4(),
      name: name.trim().isNotEmpty ? name.trim() : 'Search ${DateTime.now().toIso8601String().substring(0, 10)}',
      filter: filter,
      createdAt: DateTime.now(),
      useCount: 1,
      lastUsedAt: DateTime.now(),
      isPreset: false,
    );

    currentSearches.insert(0, newSearch);
    await _saveUserSearches(prefs, currentSearches);
    return newSearch;
  }

  /// Delete a saved search by ID (presets are ignored).
  Future<void> deleteSearch(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final currentSearches = await _getUserSearchesOnly();
    currentSearches.removeWhere((s) => s.id == id && !s.isPreset);
    await _saveUserSearches(prefs, currentSearches);
  }

  /// Mark a search as recently used to bump its ranking.
  Future<void> markUsed(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final currentSearches = await _getUserSearchesOnly();
    final index = currentSearches.indexWhere((s) => s.id == id);
    if (index >= 0) {
      final updated = currentSearches[index].copyWith(
        lastUsedAt: DateTime.now(),
        useCount: currentSearches[index].useCount + 1,
      );
      currentSearches[index] = updated;
      await _saveUserSearches(prefs, currentSearches);
    }
  }

  Future<List<SavedSearch>> _getUserSearchesOnly() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_storageKey);
    if (jsonString == null || jsonString.isEmpty) return [];
    try {
      final List<dynamic> list = jsonDecode(jsonString);
      return list.map((item) => SavedSearch.fromJson(item as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveUserSearches(SharedPreferences prefs, List<SavedSearch> searches) async {
    // Only persist user searches, not built-in presets
    final onlyUser = searches.where((s) => !s.isPreset).toList();
    final jsonString = jsonEncode(onlyUser.map((s) => s.toJson()).toList());
    await prefs.setString(_storageKey, jsonString);
  }
}
