import 'package:peggy/core/utils/tag_utils.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/transaction.dart';

enum SearchSortOption {
  dateDesc,
  dateAsc,
  amountDesc,
  amountAsc,
  merchantAsc,
}

enum TagMatchMode { any, all }

extension SearchSortOptionExtension on SearchSortOption {
  String get label {
    switch (this) {
      case SearchSortOption.dateDesc:
        return 'Date: Newest First';
      case SearchSortOption.dateAsc:
        return 'Date: Oldest First';
      case SearchSortOption.amountDesc:
        return 'Amount: High to Low';
      case SearchSortOption.amountAsc:
        return 'Amount: Low to High';
      case SearchSortOption.merchantAsc:
        return 'Merchant: A to Z';
    }
  }
}

/// Comprehensive filter model supporting single and combined multi-criteria searches.
class TransactionSearchFilter {
  /// Free-text general query across merchant, notes, institution, category, pocket.
  final String? query;

  /// Specific merchant name search.
  final String? merchant;

  /// Specific notes/description/correction reason search.
  final String? notes;

  /// Minimum amount filter.
  final double? minAmount;

  /// Maximum amount filter.
  final double? maxAmount;

  /// Start date range filter (inclusive 00:00:00).
  final DateTime? startDate;

  /// End date range filter (inclusive 23:59:59).
  final DateTime? endDate;

  /// Category filter (empty or null means all categories).
  final Set<String> categories;

  /// Specific pocket ID filter (null means all pockets).
  final int? pocketId;

  /// Pocket type filter (cash, bank, e-wallet, or null for all).
  final PocketType? pocketType;

  /// Whether transaction has an attached receipt (null = any, true = has receipt, false = no receipt).
  final bool? hasReceipt;

  /// Hashtag filter (normalized, no `#`). A transaction matches if it has any of them.
  final Set<String> tags;
  final TagMatchMode tagMatchMode;

  /// Transaction type filter (income, expense, or null for all).
  final TransactionType? type;

  /// Status filter ('completed', 'voided', 'pending', 'cancelled', or null for all).
  final String? status;

  /// Sorting preference for search results.
  final SearchSortOption sortBy;

  const TransactionSearchFilter({
    this.query,
    this.merchant,
    this.notes,
    this.minAmount,
    this.maxAmount,
    this.startDate,
    this.endDate,
    this.categories = const {},
    this.pocketId,
    this.pocketType,
    this.hasReceipt,
    this.tags = const {},
    this.tagMatchMode = TagMatchMode.any,
    this.type,
    this.status,
    this.sortBy = SearchSortOption.dateDesc,
  });

  /// Whether [tx] belongs to a pocket of [type]. A null [type] matches everything;
  /// transactions without a known pocket never match a specific type.
  static bool matchesPocketType(
    Transaction tx,
    PocketType? type,
    Map<int, PocketType>? pocketTypes,
  ) {
    if (type == null) return true;
    final id = tx.pocketId;
    return id != null && pocketTypes?[id] == type;
  }

  /// Factory for an empty/default filter.
  factory TransactionSearchFilter.empty() {
    return const TransactionSearchFilter();
  }

  /// Whether any filtering criteria is currently active.
  bool get isActive {
    return (query != null && query!.trim().isNotEmpty) ||
        (merchant != null && merchant!.trim().isNotEmpty) ||
        (notes != null && notes!.trim().isNotEmpty) ||
        minAmount != null ||
        maxAmount != null ||
        startDate != null ||
        endDate != null ||
        categories.isNotEmpty ||
        pocketId != null ||
        pocketType != null ||
        hasReceipt != null ||
        tags.isNotEmpty ||
        type != null ||
        (status != null && status!.trim().isNotEmpty);
  }

  /// Count of active filter conditions (useful for badges).
  int get activeFilterCount {
    int count = 0;
    if (query != null && query!.trim().isNotEmpty) count++;
    if (merchant != null && merchant!.trim().isNotEmpty) count++;
    if (notes != null && notes!.trim().isNotEmpty) count++;
    if (minAmount != null || maxAmount != null) count++;
    if (startDate != null || endDate != null) count++;
    if (categories.isNotEmpty) count++;
    if (pocketId != null) count++;
    if (pocketType != null) count++;
    if (hasReceipt != null) count++;
    if (tags.isNotEmpty) count++;
    if (type != null) count++;
    if (status != null && status!.trim().isNotEmpty) count++;
    return count;
  }

  /// Evaluates whether a [Transaction] matches all active criteria simultaneously.
  bool matches(
    Transaction tx, {
    Map<int, String>? pocketNames,
    Map<int, PocketType>? pocketTypes,
  }) {
    // 1. General free-text query
    if (query != null && query!.trim().isNotEmpty) {
      final q = query!.trim().toLowerCase();
      final titleMatch = tx.title.toLowerCase().contains(q);
      final descMatch = (tx.description ?? '').toLowerCase().contains(q);
      final reasonMatch = (tx.correctionReason ?? '').toLowerCase().contains(q);
      final institutionMatch = (tx.institution ?? '').toLowerCase().contains(q);
      final categoryMatch = tx.category.toLowerCase().contains(q) ||
          (tx.isSplit &&
              tx.splits!.any((s) =>
                  s.category.toLowerCase().contains(q) ||
                  (s.note != null && s.note!.toLowerCase().contains(q))));
      final pocketName = tx.pocketId != null ? (pocketNames?[tx.pocketId] ?? '') : '';
      final pocketMatch = pocketName.toLowerCase().contains(q);

      if (!titleMatch && !descMatch && !reasonMatch && !institutionMatch && !categoryMatch && !pocketMatch) {
        return false;
      }
    }

    // 2. Specific Merchant search
    if (merchant != null && merchant!.trim().isNotEmpty) {
      final m = merchant!.trim().toLowerCase();
      final titleMatch = tx.title.toLowerCase().contains(m);
      final institutionMatch = (tx.institution ?? '').toLowerCase().contains(m);
      if (!titleMatch && !institutionMatch) {
        return false;
      }
    }

    // 3. Specific Notes search
    if (notes != null && notes!.trim().isNotEmpty) {
      final n = notes!.trim().toLowerCase();
      final descMatch = (tx.description ?? '').toLowerCase().contains(n);
      final reasonMatch = (tx.correctionReason ?? '').toLowerCase().contains(n);
      final splitNoteMatch = tx.isSplit &&
          tx.splits!.any((s) => s.note != null && s.note!.toLowerCase().contains(n));
      if (!descMatch && !reasonMatch && !splitNoteMatch) {
        return false;
      }
    }

    // 4. Amount range
    if (minAmount != null && tx.amount < minAmount!) {
      return false;
    }
    if (maxAmount != null && tx.amount > maxAmount!) {
      return false;
    }

    // 5. Date range
    if (startDate != null) {
      final startDay = DateTime(startDate!.year, startDate!.month, startDate!.day);
      if (tx.date.isBefore(startDay)) {
        return false;
      }
    }
    if (endDate != null) {
      final endDay = DateTime(endDate!.year, endDate!.month, endDate!.day, 23, 59, 59, 999);
      if (tx.date.isAfter(endDay)) {
        return false;
      }
    }

    // 6. Category multi-selection
    if (categories.isNotEmpty) {
      final matchesCategory = categories.contains(tx.category) ||
          (tx.isSplit && tx.splits!.any((s) => categories.contains(s.category)));
      if (!matchesCategory) {
        return false;
      }
    }

    // 7. Pocket ID
    if (pocketId != null) {
      if (tx.pocketId != pocketId) {
        return false;
      }
    }

    // 7b. Pocket type (cash / bank / e-wallet)
    if (!matchesPocketType(tx, pocketType, pocketTypes)) {
      return false;
    }

    // 7bb. Has receipt attachment
    if (hasReceipt != null) {
      if (hasReceipt! && !tx.hasReceipt) return false;
      if (!hasReceipt! && tx.hasReceipt) return false;
    }

    // 7c. Hashtags (any-of)
    if (tags.isNotEmpty) {
      final txTags = tx.tags;
      final matchesTag = (String tag) => txTags.contains(TagUtils.normalize(tag));
      if (!(tagMatchMode == TagMatchMode.all
          ? tags.every(matchesTag)
          : tags.any(matchesTag))) {
        return false;
      }
    }

    // 8. Transaction Type
    if (type != null) {
      if (tx.type != type) {
        return false;
      }
    }

    // 9. Status
    if (status != null && status!.trim().isNotEmpty) {
      final s = status!.trim().toLowerCase();
      final txStatus = tx.status.toLowerCase();

      if (s == 'voided') {
        if (!tx.isVoided && txStatus != 'voided' && txStatus != 'cancelled') return false;
      } else if (s == 'completed') {
        if (tx.isVoided || (txStatus != 'completed' && txStatus.isNotEmpty && txStatus != 'synced')) return false;
      } else if (s == 'pending') {
        if (txStatus != 'pending' && tx.syncStatus.name != 'pending') return false;
      } else {
        if (!txStatus.contains(s)) return false;
      }
    }

    return true;
  }

  TransactionSearchFilter copyWith({
    String? query,
    bool clearQuery = false,
    String? merchant,
    bool clearMerchant = false,
    String? notes,
    bool clearNotes = false,
    double? minAmount,
    bool clearMinAmount = false,
    double? maxAmount,
    bool clearMaxAmount = false,
    DateTime? startDate,
    bool clearStartDate = false,
    DateTime? endDate,
    bool clearEndDate = false,
    Set<String>? categories,
    bool clearCategories = false,
    int? pocketId,
    bool clearPocketId = false,
    PocketType? pocketType,
    bool clearPocketType = false,
    bool? hasReceipt,
    bool clearHasReceipt = false,
    Set<String>? tags,
    TagMatchMode? tagMatchMode,
    bool clearTags = false,
    TransactionType? type,
    bool clearType = false,
    String? status,
    bool clearStatus = false,
    SearchSortOption? sortBy,
  }) {
    return TransactionSearchFilter(
      query: clearQuery ? null : (query ?? this.query),
      merchant: clearMerchant ? null : (merchant ?? this.merchant),
      notes: clearNotes ? null : (notes ?? this.notes),
      minAmount: clearMinAmount ? null : (minAmount ?? this.minAmount),
      maxAmount: clearMaxAmount ? null : (maxAmount ?? this.maxAmount),
      startDate: clearStartDate ? null : (startDate ?? this.startDate),
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      categories: clearCategories ? const {} : (categories ?? this.categories),
      pocketId: clearPocketId ? null : (pocketId ?? this.pocketId),
      pocketType: clearPocketType ? null : (pocketType ?? this.pocketType),
      hasReceipt: clearHasReceipt ? null : (hasReceipt ?? this.hasReceipt),
      tags: clearTags ? const {} : (tags ?? this.tags),
      tagMatchMode: tagMatchMode ?? this.tagMatchMode,
      type: clearType ? null : (type ?? this.type),
      status: clearStatus ? null : (status ?? this.status),
      sortBy: sortBy ?? this.sortBy,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (query != null) 'query': query,
      if (merchant != null) 'merchant': merchant,
      if (notes != null) 'notes': notes,
      if (minAmount != null) 'min_amount': minAmount,
      if (maxAmount != null) 'max_amount': maxAmount,
      if (startDate != null) 'start_date': startDate!.toIso8601String(),
      if (endDate != null) 'end_date': endDate!.toIso8601String(),
      if (categories.isNotEmpty) 'categories': categories.toList(),
      if (pocketId != null) 'pocket_id': pocketId,
      if (pocketType != null) 'pocket_type': pocketType!.name,
      if (hasReceipt != null) 'has_receipt': hasReceipt,
      if (tags.isNotEmpty) 'tags': tags.toList(),
      'tag_match_mode': tagMatchMode.name,
      if (type != null) 'type': type!.name,
      if (status != null) 'status': status,
      'sort_by': sortBy.name,
    };
  }

  factory TransactionSearchFilter.fromJson(Map<String, dynamic> json) {
    return TransactionSearchFilter(
      query: json['query'] as String?,
      merchant: json['merchant'] as String?,
      notes: json['notes'] as String?,
      minAmount: (json['min_amount'] as num?)?.toDouble(),
      maxAmount: (json['max_amount'] as num?)?.toDouble(),
      startDate: json['start_date'] != null ? DateTime.parse(json['start_date'] as String) : null,
      endDate: json['end_date'] != null ? DateTime.parse(json['end_date'] as String) : null,
      categories: json['categories'] != null ? Set<String>.from(json['categories'] as List) : const {},
      pocketId: (json['pocket_id'] as num?)?.toInt(),
      pocketType: PocketType.values
          .where((e) => e.name == json['pocket_type'])
          .firstOrNull,
      hasReceipt: json['has_receipt'] as bool?,
      tags: json['tags'] != null ? Set<String>.from(json['tags'] as List) : const {},
      tagMatchMode: json['tag_match_mode'] == 'all' ? TagMatchMode.all : TagMatchMode.any,
      type: json['type'] != null
          ? (json['type'] == 'income' ? TransactionType.income : TransactionType.expense)
          : null,
      status: json['status'] as String?,
      sortBy: json['sort_by'] != null
          ? SearchSortOption.values.firstWhere(
              (e) => e.name == json['sort_by'],
              orElse: () => SearchSortOption.dateDesc,
            )
          : SearchSortOption.dateDesc,
    );
  }
}
