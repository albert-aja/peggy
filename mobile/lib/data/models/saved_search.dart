import 'package:peggy/data/models/transaction_search_filter.dart';

/// Represents a user-saved or smart-preset transaction search configuration.
class SavedSearch {
  final String id;
  final String name;
  final TransactionSearchFilter filter;
  final DateTime createdAt;
  final DateTime? lastUsedAt;
  final int useCount;
  final bool isPreset;

  const SavedSearch({
    required this.id,
    required this.name,
    required this.filter,
    required this.createdAt,
    this.lastUsedAt,
    this.useCount = 0,
    this.isPreset = false,
  });

  SavedSearch copyWith({
    String? id,
    String? name,
    TransactionSearchFilter? filter,
    DateTime? createdAt,
    DateTime? lastUsedAt,
    int? useCount,
    bool? isPreset,
  }) {
    return SavedSearch(
      id: id ?? this.id,
      name: name ?? this.name,
      filter: filter ?? this.filter,
      createdAt: createdAt ?? this.createdAt,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      useCount: useCount ?? this.useCount,
      isPreset: isPreset ?? this.isPreset,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'filter': filter.toJson(),
      'created_at': createdAt.toIso8601String(),
      'last_used_at': lastUsedAt?.toIso8601String(),
      'use_count': useCount,
      'is_preset': isPreset,
    };
  }

  factory SavedSearch.fromJson(Map<String, dynamic> json) {
    return SavedSearch(
      id: json['id'] as String,
      name: json['name'] as String,
      filter: TransactionSearchFilter.fromJson(json['filter'] as Map<String, dynamic>),
      createdAt: DateTime.parse(json['created_at'] as String),
      lastUsedAt: json['last_used_at'] != null ? DateTime.parse(json['last_used_at'] as String) : null,
      useCount: (json['use_count'] as num?)?.toInt() ?? 0,
      isPreset: json['is_preset'] == true,
    );
  }
}
