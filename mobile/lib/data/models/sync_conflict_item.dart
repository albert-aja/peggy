import 'dart:convert';

/// Represents a detected synchronization conflict stored locally in SQLite
/// to guarantee persistence across application restarts and network interruptions.
class SyncConflictItem {
  final String id;
  final String operationId;
  final String clientId;
  final int? serverTransactionId;
  final String entityType;
  final Map<String, dynamic> localPayload;
  final Map<String, dynamic> serverPayload;
  final List<String> conflictingFields;
  final List<String> allowedResolutions;
  final String conflictReason;
  final int serverVersion;
  final int localVersion;
  final String status; // UNRESOLVED, RESOLVED, DISCARDED
  final String? resolutionType;
  final DateTime createdAt;
  final DateTime? resolvedAt;

  SyncConflictItem({
    required this.id,
    required this.operationId,
    required this.clientId,
    this.serverTransactionId,
    this.entityType = 'transaction',
    required this.localPayload,
    required this.serverPayload,
    required this.conflictingFields,
    required this.allowedResolutions,
    required this.conflictReason,
    this.serverVersion = 1,
    this.localVersion = 1,
    this.status = 'UNRESOLVED',
    this.resolutionType,
    DateTime? createdAt,
    this.resolvedAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'operation_id': operationId,
      'client_id': clientId,
      'server_transaction_id': serverTransactionId,
      'entity_type': entityType,
      'local_payload': jsonEncode(localPayload),
      'server_payload': jsonEncode(serverPayload),
      'conflicting_fields': jsonEncode(conflictingFields),
      'allowed_resolutions': jsonEncode(allowedResolutions),
      'conflict_reason': conflictReason,
      'server_version': serverVersion,
      'local_version': localVersion,
      'status': status,
      'resolution_type': resolutionType,
      'created_at': createdAt.toIso8601String(),
      'resolved_at': resolvedAt?.toIso8601String(),
    };
  }

  factory SyncConflictItem.fromMap(Map<String, dynamic> map) {
    Map<String, dynamic> decodeMap(dynamic value) {
      if (value == null) return {};
      if (value is Map<String, dynamic>) return value;
      try {
        return jsonDecode(value as String) as Map<String, dynamic>;
      } catch (_) {
        return {};
      }
    }

    List<String> decodeList(dynamic value) {
      if (value == null) return [];
      if (value is List) return value.map((e) => e.toString()).toList();
      try {
        final decoded = jsonDecode(value as String);
        if (decoded is List) {
          return decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {}
      return [];
    }

    return SyncConflictItem(
      id: map['id'] as String,
      operationId: map['operation_id'] as String,
      clientId: map['client_id'] as String,
      serverTransactionId: map['server_transaction_id'] as int?,
      entityType: (map['entity_type'] as String?) ?? 'transaction',
      localPayload: decodeMap(map['local_payload']),
      serverPayload: decodeMap(map['server_payload']),
      conflictingFields: decodeList(map['conflicting_fields']),
      allowedResolutions: decodeList(map['allowed_resolutions']),
      conflictReason: (map['conflict_reason'] as String?) ?? 'VERSION_MISMATCH',
      serverVersion: (map['server_version'] as int?) ?? 1,
      localVersion: (map['local_version'] as int?) ?? 1,
      status: (map['status'] as String?) ?? 'UNRESOLVED',
      resolutionType: map['resolution_type'] as String?,
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : DateTime.now(),
      resolvedAt: map['resolved_at'] != null
          ? DateTime.parse(map['resolved_at'] as String)
          : null,
    );
  }

  SyncConflictItem copyWith({
    String? id,
    String? operationId,
    String? clientId,
    int? serverTransactionId,
    String? entityType,
    Map<String, dynamic>? localPayload,
    Map<String, dynamic>? serverPayload,
    List<String>? conflictingFields,
    List<String>? allowedResolutions,
    String? conflictReason,
    int? serverVersion,
    int? localVersion,
    String? status,
    String? resolutionType,
    DateTime? createdAt,
    DateTime? resolvedAt,
  }) {
    return SyncConflictItem(
      id: id ?? this.id,
      operationId: operationId ?? this.operationId,
      clientId: clientId ?? this.clientId,
      serverTransactionId: serverTransactionId ?? this.serverTransactionId,
      entityType: entityType ?? this.entityType,
      localPayload: localPayload ?? this.localPayload,
      serverPayload: serverPayload ?? this.serverPayload,
      conflictingFields: conflictingFields ?? this.conflictingFields,
      allowedResolutions: allowedResolutions ?? this.allowedResolutions,
      conflictReason: conflictReason ?? this.conflictReason,
      serverVersion: serverVersion ?? this.serverVersion,
      localVersion: localVersion ?? this.localVersion,
      status: status ?? this.status,
      resolutionType: resolutionType ?? this.resolutionType,
      createdAt: createdAt ?? this.createdAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }
}
