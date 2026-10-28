import 'dart:convert';
import 'package:peggy/core/utils/tag_utils.dart';
import 'package:peggy/data/models/transaction_category_split.dart';

enum TransactionType { income, expense }

enum SyncStatus { synced, pending, failed }

class Transaction {
  final String id;
  final String title;
  final double amount;
  final TransactionType type;
  final String category;
  final DateTime date;
  final String? description;
  final String userId;
  final int? pocketId;
  final int version;
  final SyncStatus syncStatus;
  final bool isDeleted;
  final String status; // 'completed', 'voided', 'pending', 'cancelled'
  final String? correctionReason;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? attachmentUrl;
  final String? institution;
  final List<TransactionCategorySplit>? splits;

  Transaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.category,
    required this.date,
    this.description,
    this.userId = '',
    this.pocketId,
    this.version = 1,
    this.syncStatus = SyncStatus.synced,
    this.isDeleted = false,
    this.status = 'completed',
    this.correctionReason,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.attachmentUrl,
    this.institution,
    this.splits,
  })  : createdAt = createdAt ?? date,
        updatedAt = updatedAt ?? DateTime.now();

  bool get isIncome => type == TransactionType.income;
  bool get isExpense => type == TransactionType.expense;
  bool get isVoided => status.toLowerCase() == 'voided';
  double get signedAmount => isIncome ? amount : -amount;
  bool get hasReceipt => attachmentUrl != null && attachmentUrl!.isNotEmpty;

  /// Whether this transaction is split across multiple categories
  bool get isSplit => splits != null && splits!.isNotEmpty;

  /// Hashtags found in the notes and split notes (normalized, unique).
  List<String> get tags {
    final all = <String>{...TagUtils.extract(description)};
    if (isSplit) {
      for (final s in splits!) {
        all.addAll(TagUtils.extract(s.note));
      }
    }
    return all.toList();
  }

  /// Total sum of all split amounts
  double get splitsTotal =>
      splits?.fold<double>(0.0, (sum, s) => sum + s.amount) ?? 0.0;

  // Convert to JSON for storage / network
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'type': type == TransactionType.income ? 'TransactionType.income' : 'TransactionType.expense',
      'category': category,
      'date': date.toUtc().toIso8601String(),
      'description': description,
      'user_id': userId,
      'pocket_id': pocketId,
      'version': version,
      'sync_status': syncStatus.name,
      'is_deleted': isDeleted,
      'status': status,
      'correction_reason': correctionReason,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
      'attachment_url': attachmentUrl,
      'institution': institution,
      'splits': splits?.map((s) => s.toJson()).toList(),
    };
  }

  // Create from JSON
  factory Transaction.fromJson(Map<String, dynamic> json) {
    List<TransactionCategorySplit>? parsedSplits;
    if (json['splits'] is List) {
      parsedSplits = (json['splits'] as List)
          .map((s) => TransactionCategorySplit.fromJson(s as Map<String, dynamic>))
          .toList();
    } else if (json['metadata'] != null) {
      try {
        final meta = json['metadata'] is String
            ? jsonDecode(json['metadata'] as String)
            : json['metadata'];
        if (meta is Map<String, dynamic> && meta['splits'] is List) {
          parsedSplits = (meta['splits'] as List)
              .map((s) => TransactionCategorySplit.fromJson(s as Map<String, dynamic>))
              .toList();
        }
      } catch (_) {}
    }

    return Transaction(
      id: json['id'] as String,
      title: (json['title'] ?? json['merchant_name'] ?? '') as String,
      amount: (json['amount'] as num).toDouble(),
      type: (json['type'] == 'TransactionType.income' ||
              json['type'] == 'income' ||
              json['transactionType'] == 'income')
          ? TransactionType.income
          : TransactionType.expense,
      category: (json['category'] ?? 'general') as String,
      date: DateTime.parse((json['date'] ?? json['transaction_time'] ?? json['transactionTime'] ?? DateTime.now().toIso8601String()) as String).toLocal(),
      description: json['description'] as String?,
      userId: (json['user_id'] ?? json['userId'] ?? '').toString(),
      pocketId: json['pocket_id'] != null ? (json['pocket_id'] as num).toInt() : (json['pocketId'] != null ? (json['pocketId'] as num).toInt() : null),
      version: json['version'] != null ? (json['version'] as num).toInt() : 1,
      syncStatus: _parseSyncStatus(json['sync_status'] ?? json['syncStatus']),
      isDeleted: json['is_deleted'] == true || json['is_deleted'] == 1,
      status: (json['status'] ?? ((json['is_deleted'] == true || json['is_deleted'] == 1) ? 'voided' : 'completed')) as String,
      correctionReason: (json['correction_reason'] ?? json['correctionReason']) as String?,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at'] as String).toLocal() : null,
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at'] as String).toLocal() : null,
      attachmentUrl: (json['attachment_url'] ?? json['attachmentUrl']) as String?,
      institution: (json['institution'] ?? json['institution_name']) as String?,
      splits: parsedSplits,
    );
  }

  // Convert to SQLite Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'pocket_id': pocketId,
      'title': title,
      'amount': amount,
      'type': type.name,
      'category': category,
      'date': date.toUtc().toIso8601String(),
      'description': description,
      'version': version,
      'sync_status': syncStatus.name,
      'is_deleted': isDeleted ? 1 : 0,
      'status': status,
      'correction_reason': correctionReason,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
      'attachment_url': attachmentUrl,
      'institution': institution,
      'splits_json': splits != null && splits!.isNotEmpty
          ? jsonEncode(splits!.map((s) => s.toMap()).toList())
          : null,
    };
  }

  // Create from SQLite Map
  factory Transaction.fromMap(Map<String, dynamic> map) {
    final isDel = (map['is_deleted'] as int?) == 1;

    List<TransactionCategorySplit>? parsedSplits;
    final rawSplitsJson = map['splits_json'] as String?;
    if (rawSplitsJson != null && rawSplitsJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawSplitsJson);
        if (decoded is List) {
          parsedSplits = decoded
              .map((s) => TransactionCategorySplit.fromMap(s as Map<String, dynamic>))
              .toList();
        }
      } catch (_) {}
    }

    return Transaction(
      id: map['id'] as String,
      userId: (map['user_id'] ?? '').toString(),
      pocketId: map['pocket_id'] as int?,
      title: map['title'] as String,
      amount: (map['amount'] as num).toDouble(),
      type: map['type'] == 'income' ? TransactionType.income : TransactionType.expense,
      category: map['category'] as String,
      date: DateTime.parse(map['date'] as String).toLocal(),
      description: map['description'] as String?,
      version: (map['version'] as int?) ?? 1,
      syncStatus: _parseSyncStatus(map['sync_status']),
      isDeleted: isDel,
      status: (map['status'] ?? (isDel ? 'voided' : 'completed')) as String,
      correctionReason: map['correction_reason'] as String?,
      createdAt: map['created_at'] != null ? DateTime.parse(map['created_at'] as String).toLocal() : DateTime.now(),
      updatedAt: map['updated_at'] != null ? DateTime.parse(map['updated_at'] as String).toLocal() : DateTime.now(),
      attachmentUrl: map['attachment_url'] as String?,
      institution: map['institution'] as String?,
      splits: parsedSplits,
    );
  }

  static SyncStatus _parseSyncStatus(dynamic status) {
    if (status == null) return SyncStatus.synced;
    final str = status.toString().toLowerCase();
    if (str.contains('pending')) return SyncStatus.pending;
    if (str.contains('failed')) return SyncStatus.failed;
    return SyncStatus.synced;
  }

  // Copy with for updates
  Transaction copyWith({
    String? id,
    String? title,
    double? amount,
    TransactionType? type,
    String? category,
    DateTime? date,
    String? description,
    String? userId,
    int? pocketId,
    int? version,
    SyncStatus? syncStatus,
    bool? isDeleted,
    String? status,
    String? correctionReason,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? attachmentUrl,
    String? institution,
    List<TransactionCategorySplit>? splits,
  }) {
    return Transaction(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      category: category ?? this.category,
      date: date ?? this.date,
      description: description ?? this.description,
      userId: userId ?? this.userId,
      pocketId: pocketId ?? this.pocketId,
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
      isDeleted: isDeleted ?? this.isDeleted,
      status: status ?? this.status,
      correctionReason: correctionReason ?? this.correctionReason,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      attachmentUrl: attachmentUrl ?? this.attachmentUrl,
      institution: institution ?? this.institution,
      splits: splits ?? this.splits,
    );
  }
}

