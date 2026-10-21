import 'dart:convert';

/// Represents a single immutable audit entry in a transaction's lifecycle.
/// Preserves previous values, new values, the user's correction reason,
/// and the exact financial impact applied to a Pocket's balance.
class TransactionAuditEntry {
  final String id;
  final String transactionId;
  final String userId;
  final String action; // 'created', 'edited', 'voided', 'restored', 'deleted'
  final String? reason;
  final Map<String, dynamic>? previousValues;
  final Map<String, dynamic>? newValues;
  final double balanceDelta; // Financial net impact on pocket balance
  final int? pocketId;
  final String? pocketName;
  final DateTime createdAt;

  const TransactionAuditEntry({
    required this.id,
    required this.transactionId,
    required this.userId,
    required this.action,
    this.reason,
    this.previousValues,
    this.newValues,
    this.balanceDelta = 0.0,
    this.pocketId,
    this.pocketName,
    required this.createdAt,
  });

  bool get isCreation => action.toLowerCase() == 'created';
  bool get isEdit => action.toLowerCase() == 'edited';
  bool get isVoid => action.toLowerCase() == 'voided';
  bool get isRestore => action.toLowerCase() == 'restored';
  bool get isDelete => action.toLowerCase() == 'deleted';

  /// Generates a list of human-readable diff descriptions between previous and new values.
  List<String> getDiffSummaries() {
    if (previousValues == null || newValues == null) {
      if (isCreation) return ['Initial transaction entry'];
      if (isVoid) return ['Transaction voided (balance reversed)'];
      if (isRestore) return ['Transaction restored (balance re-applied)'];
      return [];
    }

    final diffs = <String>[];
    final prev = previousValues!;
    final curr = newValues!;

    if (prev['amount'] != null && curr['amount'] != null) {
      final prevAmt = (prev['amount'] as num).toDouble();
      final currAmt = (curr['amount'] as num).toDouble();
      if ((prevAmt - currAmt).abs() > 0.001) {
        diffs.add('Amount: $prevAmt → $currAmt');
      }
    }

    if (prev['title'] != curr['title'] && curr['title'] != null) {
      diffs.add('Title: "${prev['title'] ?? ''}" → "${curr['title']}"');
    }

    if (prev['type'] != curr['type'] && curr['type'] != null) {
      diffs.add('Type: ${prev['type']} → ${curr['type']}');
    }

    if (prev['pocket_id'] != curr['pocket_id']) {
      diffs.add('Pocket: #${prev['pocket_id'] ?? 'none'} → #${curr['pocket_id'] ?? 'none'}');
    }

    if (prev['category'] != curr['category'] && curr['category'] != null) {
      diffs.add('Category: ${prev['category']} → ${curr['category']}');
    }

    if (prev['date'] != curr['date'] && curr['date'] != null) {
      final prevDateStr = prev['date'].toString().split('T').first;
      final currDateStr = curr['date'].toString().split('T').first;
      if (prevDateStr != currDateStr) {
        diffs.add('Date: $prevDateStr → $currDateStr');
      }
    }

    return diffs;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'transaction_id': transactionId,
      'user_id': userId,
      'action': action,
      'reason': reason,
      'previous_values': previousValues != null ? jsonEncode(previousValues) : null,
      'new_values': newValues != null ? jsonEncode(newValues) : null,
      'balance_delta': balanceDelta,
      'pocket_id': pocketId,
      'pocket_name': pocketName,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory TransactionAuditEntry.fromMap(Map<String, dynamic> map) {
    Map<String, dynamic>? parseJson(dynamic value) {
      if (value == null) return null;
      if (value is Map<String, dynamic>) return value;
      if (value is String && value.isNotEmpty) {
        try {
          return jsonDecode(value) as Map<String, dynamic>;
        } catch (_) {
          return null;
        }
      }
      return null;
    }

    return TransactionAuditEntry(
      id: map['id'] as String,
      transactionId: (map['transaction_id'] ?? map['transactionId']) as String,
      userId: (map['user_id'] ?? map['userId'] ?? '').toString(),
      action: (map['action'] ?? 'created') as String,
      reason: map['reason'] as String?,
      previousValues: parseJson(map['previous_values'] ?? map['previousValues']),
      newValues: parseJson(map['new_values'] ?? map['newValues']),
      balanceDelta: ((map['balance_delta'] ?? map['balanceDelta'] ?? 0.0) as num).toDouble(),
      pocketId: map['pocket_id'] != null ? (map['pocket_id'] as num).toInt() : (map['pocketId'] != null ? (map['pocketId'] as num).toInt() : null),
      pocketName: (map['pocket_name'] ?? map['pocketName']) as String?,
      createdAt: map['created_at'] != null ? DateTime.parse(map['created_at'] as String) : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => toMap();
  factory TransactionAuditEntry.fromJson(Map<String, dynamic> json) => TransactionAuditEntry.fromMap(json);

  TransactionAuditEntry copyWith({
    String? id,
    String? transactionId,
    String? userId,
    String? action,
    String? reason,
    Map<String, dynamic>? previousValues,
    Map<String, dynamic>? newValues,
    double? balanceDelta,
    int? pocketId,
    String? pocketName,
    DateTime? createdAt,
  }) {
    return TransactionAuditEntry(
      id: id ?? this.id,
      transactionId: transactionId ?? this.transactionId,
      userId: userId ?? this.userId,
      action: action ?? this.action,
      reason: reason ?? this.reason,
      previousValues: previousValues ?? this.previousValues,
      newValues: newValues ?? this.newValues,
      balanceDelta: balanceDelta ?? this.balanceDelta,
      pocketId: pocketId ?? this.pocketId,
      pocketName: pocketName ?? this.pocketName,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
