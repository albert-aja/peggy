import 'package:peggy/data/models/transaction.dart';

/// Pure domain entity representing a financial transaction.
/// Decoupled from serialization formats and persistent storage layers.
class TransactionEntity {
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
  final String status;
  final String? correctionReason;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? attachmentUrl;
  final String? institution;

  const TransactionEntity({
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
    required this.createdAt,
    required this.updatedAt,
    this.attachmentUrl,
    this.institution,
  });

  /// Business logic getters
  bool get isIncome => type == TransactionType.income;
  bool get isExpense => type == TransactionType.expense;
  bool get isVoided => status.toLowerCase() == 'voided';
  double get signedAmount => isExpense ? -amount.abs() : amount.abs();
  bool get hasReceipt => attachmentUrl != null && attachmentUrl!.isNotEmpty;

  /// Model conversion bridge
  Transaction toModel() {
    return Transaction(
      id: id,
      title: title,
      amount: amount,
      type: type,
      category: category,
      date: date,
      description: description,
      userId: userId,
      pocketId: pocketId,
      version: version,
      syncStatus: syncStatus,
      isDeleted: isDeleted,
      status: status,
      correctionReason: correctionReason,
      createdAt: createdAt,
      updatedAt: updatedAt,
      attachmentUrl: attachmentUrl,
      institution: institution,
    );
  }

  factory TransactionEntity.fromModel(Transaction model) {
    return TransactionEntity(
      id: model.id,
      title: model.title,
      amount: model.amount,
      type: model.type,
      category: model.category,
      date: model.date,
      description: model.description,
      userId: model.userId,
      pocketId: model.pocketId,
      version: model.version,
      syncStatus: model.syncStatus,
      isDeleted: model.isDeleted,
      status: model.status,
      correctionReason: model.correctionReason,
      createdAt: model.createdAt,
      updatedAt: model.updatedAt,
      attachmentUrl: model.attachmentUrl,
      institution: model.institution,
    );
  }

  TransactionEntity copyWith({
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
  }) {
    return TransactionEntity(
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
    );
  }
}
