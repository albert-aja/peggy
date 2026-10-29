import 'dart:convert';
import 'package:uuid/uuid.dart';
import 'package:peggy/data/models/transaction.dart';

/// Represents a reusable fast transaction preset for 1-tap logging
/// (e.g. "Daily Kopi Kenangan Rp 22.000", "MRT Commute Rp 14.000", "Weekly Futsal Rp 45.000").
class TransactionTemplate {
  final String id;
  final String userId;
  final String title;
  final double amount;
  final TransactionType type;
  final String category;
  final int? pocketId;
  final String? institution;
  final String? description;
  final List<String> tags;
  final String? icon;
  final int? colorValue;
  final int useCount;
  final DateTime? lastUsedAt;
  final bool isPinned;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  TransactionTemplate({
    required this.id,
    this.userId = '',
    required this.title,
    required this.amount,
    this.type = TransactionType.expense,
    required this.category,
    this.pocketId,
    this.institution,
    this.description,
    this.tags = const [],
    this.icon,
    this.colorValue,
    this.useCount = 0,
    this.lastUsedAt,
    this.isPinned = false,
    this.sortOrder = 0,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  bool get isIncome => type == TransactionType.income;
  bool get isExpense => type == TransactionType.expense;

  /// Generate a ready-to-commit Transaction instance from this template
  Transaction toTransaction({
    DateTime? date,
    String? customUserId,
    int? fallbackPocketId,
    String? id,
  }) {
    // Append tags to description if not already present
    String? fullDesc = description;
    if (tags.isNotEmpty) {
      final tagString = tags
          .map((t) => t.startsWith('#') ? t : '#$t')
          .join(' ');
      if (fullDesc == null || fullDesc.trim().isEmpty) {
        fullDesc = tagString;
      } else if (!fullDesc.contains(tags.first)) {
        fullDesc = '$fullDesc $tagString';
      }
    }

    final now = DateTime.now();
    return Transaction(
      id: id ?? const Uuid().v4(),
      userId: (customUserId != null && customUserId.isNotEmpty)
          ? customUserId
          : userId,
      title: title,
      amount: amount,
      type: type,
      category: category,
      date: date ?? now,
      description: fullDesc,
      pocketId: pocketId ?? fallbackPocketId,
      institution: institution ?? (type == TransactionType.expense ? 'Cash' : null),
      createdAt: now,
      updatedAt: now,
      status: 'completed',
      syncStatus: SyncStatus.pending,
    );
  }

  TransactionTemplate copyWith({
    String? id,
    String? userId,
    String? title,
    double? amount,
    TransactionType? type,
    String? category,
    int? pocketId,
    String? institution,
    String? description,
    List<String>? tags,
    String? icon,
    int? colorValue,
    int? useCount,
    DateTime? lastUsedAt,
    bool? isPinned,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TransactionTemplate(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      category: category ?? this.category,
      pocketId: pocketId ?? this.pocketId,
      institution: institution ?? this.institution,
      description: description ?? this.description,
      tags: tags ?? this.tags,
      icon: icon ?? this.icon,
      colorValue: colorValue ?? this.colorValue,
      useCount: useCount ?? this.useCount,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      isPinned: isPinned ?? this.isPinned,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'amount': amount,
      'type': type == TransactionType.income ? 'income' : 'expense',
      'category': category,
      'pocket_id': pocketId,
      'institution': institution,
      'description': description,
      'tags': jsonEncode(tags),
      'icon': icon,
      'color_value': colorValue,
      'use_count': useCount,
      'last_used_at': lastUsedAt?.toUtc().toIso8601String(),
      'is_pinned': isPinned ? 1 : 0,
      'sort_order': sortOrder,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory TransactionTemplate.fromMap(Map<String, dynamic> map) {
    List<String> parsedTags = [];
    if (map['tags'] != null) {
      if (map['tags'] is List) {
        parsedTags = List<String>.from(map['tags']);
      } else if (map['tags'] is String && (map['tags'] as String).isNotEmpty) {
        try {
          final decoded = jsonDecode(map['tags'] as String);
          if (decoded is List) {
            parsedTags = decoded.map((e) => e.toString()).toList();
          }
        } catch (_) {
          parsedTags = (map['tags'] as String)
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();
        }
      }
    }

    TransactionType parsedType = TransactionType.expense;
    final typeStr = map['type']?.toString().toLowerCase() ?? '';
    if (typeStr.contains('income')) {
      parsedType = TransactionType.income;
    }

    return TransactionTemplate(
      id: map['id']?.toString() ?? const Uuid().v4(),
      userId: map['user_id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      amount: (map['amount'] is num)
          ? (map['amount'] as num).toDouble()
          : double.tryParse(map['amount']?.toString() ?? '0') ?? 0.0,
      type: parsedType,
      category: map['category']?.toString() ?? 'food',
      pocketId: map['pocket_id'] != null
          ? int.tryParse(map['pocket_id'].toString())
          : null,
      institution: map['institution']?.toString(),
      description: map['description']?.toString(),
      tags: parsedTags,
      icon: map['icon']?.toString(),
      colorValue: map['color_value'] != null
          ? int.tryParse(map['color_value'].toString())
          : null,
      useCount: (map['use_count'] is num)
          ? (map['use_count'] as num).toInt()
          : int.tryParse(map['use_count']?.toString() ?? '0') ?? 0,
      lastUsedAt: map['last_used_at'] != null
          ? DateTime.tryParse(map['last_used_at'].toString())?.toLocal()
          : null,
      isPinned: map['is_pinned'] == 1 ||
          map['is_pinned'] == true ||
          map['is_pinned'] == '1',
      sortOrder: (map['sort_order'] is num)
          ? (map['sort_order'] as num).toInt()
          : int.tryParse(map['sort_order']?.toString() ?? '0') ?? 0,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())?.toLocal() ??
              DateTime.now()
          : DateTime.now(),
      updatedAt: map['updated_at'] != null
          ? DateTime.tryParse(map['updated_at'].toString())?.toLocal() ??
              DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => toMap();
  factory TransactionTemplate.fromJson(Map<String, dynamic> json) =>
      TransactionTemplate.fromMap(json);
}
