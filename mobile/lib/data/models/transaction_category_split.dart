/// Represents a single categorical split item within a transaction.
/// E.g., a Rp 600.000 supermarket transaction split into:
/// - Rp 350.000 Groceries (note: "Vegetables, chicken, rice")
/// - Rp 150.000 Toiletries (note: "Shampoo, body wash, detergent")
/// - Rp 100.000 Snacks (note: "Chips, cookies, soft drinks")
class TransactionCategorySplit {
  final String id;
  final String transactionId;
  final String category;
  final double amount;
  final String? note;
  final String? subcategoryId;

  const TransactionCategorySplit({
    required this.id,
    required this.transactionId,
    required this.category,
    required this.amount,
    this.note,
    this.subcategoryId,
  });

  /// Convert to SQLite representation
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'transaction_id': transactionId,
      'category': category,
      'amount': amount,
      'note': note,
      'subcategory_id': subcategoryId,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  /// Create from SQLite row map
  factory TransactionCategorySplit.fromMap(Map<String, dynamic> map) {
    return TransactionCategorySplit(
      id: (map['id'] ?? '').toString(),
      transactionId: (map['transaction_id'] ?? '').toString(),
      category: (map['category'] ?? 'other').toString(),
      amount: ((map['amount'] as num?) ?? 0.0).toDouble(),
      note: map['note'] as String?,
      subcategoryId: map['subcategory_id'] as String?,
    );
  }

  /// Convert to JSON payload (for network sync & outbox payload)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'transaction_id': transactionId,
      'category': category,
      'amount': amount,
      'note': note,
      'subcategory_id': subcategoryId,
    };
  }

  /// Create from JSON payload
  factory TransactionCategorySplit.fromJson(Map<String, dynamic> json) {
    return TransactionCategorySplit(
      id: (json['id'] ?? '').toString(),
      transactionId: (json['transaction_id'] ?? json['transactionId'] ?? '').toString(),
      category: (json['category'] ?? 'other').toString(),
      amount: ((json['amount'] as num?) ?? 0.0).toDouble(),
      note: (json['note'] ?? json['description']) as String?,
      subcategoryId: (json['subcategory_id'] ?? json['subcategoryId']) as String?,
    );
  }

  TransactionCategorySplit copyWith({
    String? id,
    String? transactionId,
    String? category,
    double? amount,
    String? note,
    String? subcategoryId,
  }) {
    return TransactionCategorySplit(
      id: id ?? this.id,
      transactionId: transactionId ?? this.transactionId,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      note: note ?? this.note,
      subcategoryId: subcategoryId ?? this.subcategoryId,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TransactionCategorySplit &&
        other.id == id &&
        other.transactionId == transactionId &&
        other.category == category &&
        (other.amount - amount).abs() < 0.0001 &&
        other.note == note &&
        other.subcategoryId == subcategoryId;
  }

  @override
  int get hashCode => Object.hash(id, transactionId, category, amount, note, subcategoryId);

  @override
  String toString() {
    return 'TransactionCategorySplit(id: $id, cat: $category, amount: $amount, note: $note)';
  }
}
