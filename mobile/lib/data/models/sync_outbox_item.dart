import 'dart:convert';

class SyncOutboxItem {
  final String operationId;
  final String userId;
  final String entityType;
  final String entityId;
  final String operationType; // CREATE, UPDATE, DELETE
  final Map<String, dynamic> payload;
  final int version;
  final int retryCount;
  final DateTime? lastAttemptAt;
  final String? lastError;
  final String status; // PENDING, PROCESSING, FAILED
  final DateTime createdAt;

  SyncOutboxItem({
    required this.operationId,
    required this.userId,
    required this.entityType,
    required this.entityId,
    required this.operationType,
    required this.payload,
    required this.version,
    this.retryCount = 0,
    this.lastAttemptAt,
    this.lastError,
    this.status = 'PENDING',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'operation_id': operationId,
      'user_id': userId,
      'entity_type': entityType,
      'entity_id': entityId,
      'operation_type': operationType,
      'payload': jsonEncode(payload),
      'version': version,
      'retry_count': retryCount,
      'last_attempt_at': lastAttemptAt?.toIso8601String(),
      'last_error': lastError,
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory SyncOutboxItem.fromMap(Map<String, dynamic> map) {
    Map<String, dynamic> decodedPayload = {};
    if (map['payload'] != null) {
      try {
        decodedPayload = jsonDecode(map['payload'] as String) as Map<String, dynamic>;
      } catch (_) {
        decodedPayload = {};
      }
    }

    return SyncOutboxItem(
      operationId: map['operation_id'] as String,
      userId: map['user_id'] as String,
      entityType: map['entity_type'] as String,
      entityId: map['entity_id'] as String,
      operationType: map['operation_type'] as String,
      payload: decodedPayload,
      version: (map['version'] as int?) ?? 1,
      retryCount: (map['retry_count'] as int?) ?? 0,
      lastAttemptAt: map['last_attempt_at'] != null
          ? DateTime.parse(map['last_attempt_at'] as String)
          : null,
      lastError: map['last_error'] as String?,
      status: (map['status'] as String?) ?? 'PENDING',
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toBackendOperation() {
    final rawDate = payload['date'] ?? payload['transaction_time'] ?? createdAt.toIso8601String();
    DateTime? dt;
    if (rawDate is DateTime) {
      dt = rawDate;
    } else if (rawDate is String) {
      dt = DateTime.tryParse(rawDate);
    }
    final formattedTime = dt != null ? dt.toUtc().toIso8601String() : createdAt.toUtc().toIso8601String();

    String? metadata;
    if (payload['metadata'] != null) {
      metadata = payload['metadata'].toString();
    } else if (payload['splits_json'] != null) {
      try {
        metadata = jsonEncode({'splits': jsonDecode(payload['splits_json'] as String)});
      } catch (_) {}
    } else if (payload['splits'] != null) {
      try {
        metadata = jsonEncode({'splits': payload['splits']});
      } catch (_) {}
    }

    return {
      'operationId': operationId,
      'type': operationType,
      'clientId': entityId,
      'pocketId': payload['pocket_id'] ?? payload['pocketId'],
      'amount': payload['amount'],
      'transactionType': payload['type'] ?? payload['transactionType'] ?? 'expense',
      'category': payload['category'],
      'merchantName': payload['merchant_name'] ?? payload['title'],
      'description': payload['description'],
      'metadata': metadata,
      'transactionTime': formattedTime,
      'version': version,
    };
  }

  SyncOutboxItem copyWith({
    String? operationId,
    String? userId,
    String? entityType,
    String? entityId,
    String? operationType,
    Map<String, dynamic>? payload,
    int? version,
    int? retryCount,
    DateTime? lastAttemptAt,
    String? lastError,
    String? status,
    DateTime? createdAt,
  }) {
    return SyncOutboxItem(
      operationId: operationId ?? this.operationId,
      userId: userId ?? this.userId,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      operationType: operationType ?? this.operationType,
      payload: payload ?? this.payload,
      version: version ?? this.version,
      retryCount: retryCount ?? this.retryCount,
      lastAttemptAt: lastAttemptAt ?? this.lastAttemptAt,
      lastError: lastError ?? this.lastError,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
