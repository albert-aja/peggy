import 'dart:convert';
import 'package:crypto/crypto.dart';

/// Status of offline cryptographic receipt attestation.
enum ReceiptAttestationStatus {
  attested,
  verified,
  tampered,
  pendingUpload,
  synced,
}

/// Domain model representing an immutable offline cryptographic receipt attestation.
///
/// Guaranteed local provenance: Camera receipt photos are hashed with SHA-256
/// and timestamped/signed on-device before cloud upload.
class ReceiptAttestation {
  final String id;
  final String receiptId;
  final String? transactionId;
  final String userId;
  final String sha256Hash;
  final int fileSizeBytes;
  final String fileName;
  final String mimeType;
  final DateTime capturedAt;
  final DateTime attestationTimestamp;
  final String deviceId;
  final String signature;
  final String keyId;
  final ReceiptAttestationStatus provenanceStatus;
  final Map<String, dynamic> metadata;
  final bool burnInApplied;
  final DateTime createdAt;

  const ReceiptAttestation({
    required this.id,
    required this.receiptId,
    this.transactionId,
    required this.userId,
    required this.sha256Hash,
    required this.fileSizeBytes,
    required this.fileName,
    required this.mimeType,
    required this.capturedAt,
    required this.attestationTimestamp,
    required this.deviceId,
    required this.signature,
    required this.keyId,
    this.provenanceStatus = ReceiptAttestationStatus.attested,
    this.metadata = const {},
    this.burnInApplied = false,
    required this.createdAt,
  });

  /// Canonical string payload that is HMAC-signed for tamper-evident sealing.
  String get canonicalSigningPayload =>
      '$receiptId|$sha256Hash|$fileSizeBytes|${attestationTimestamp.toUtc().millisecondsSinceEpoch}|$deviceId|$userId|$keyId';

  /// Short truncated hash for UI pills (e.g., "7f8a...3e41")
  String get shortHash {
    if (sha256Hash.length <= 12) return sha256Hash;
    return '${sha256Hash.substring(0, 6)}...${sha256Hash.substring(sha256Hash.length - 6)}';
  }

  /// Human readable file size
  String get formattedFileSize {
    if (fileSizeBytes < 1024) return '$fileSizeBytes B';
    if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  ReceiptAttestation copyWith({
    String? id,
    String? receiptId,
    String? transactionId,
    String? userId,
    String? sha256Hash,
    int? fileSizeBytes,
    String? fileName,
    String? mimeType,
    DateTime? capturedAt,
    DateTime? attestationTimestamp,
    String? deviceId,
    String? signature,
    String? keyId,
    ReceiptAttestationStatus? provenanceStatus,
    Map<String, dynamic>? metadata,
    bool? burnInApplied,
    DateTime? createdAt,
  }) {
    return ReceiptAttestation(
      id: id ?? this.id,
      receiptId: receiptId ?? this.receiptId,
      transactionId: transactionId ?? this.transactionId,
      userId: userId ?? this.userId,
      sha256Hash: sha256Hash ?? this.sha256Hash,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      fileName: fileName ?? this.fileName,
      mimeType: mimeType ?? this.mimeType,
      capturedAt: capturedAt ?? this.capturedAt,
      attestationTimestamp: attestationTimestamp ?? this.attestationTimestamp,
      deviceId: deviceId ?? this.deviceId,
      signature: signature ?? this.signature,
      keyId: keyId ?? this.keyId,
      provenanceStatus: provenanceStatus ?? this.provenanceStatus,
      metadata: metadata ?? this.metadata,
      burnInApplied: burnInApplied ?? this.burnInApplied,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'receiptId': receiptId,
      'transactionId': transactionId,
      'userId': userId,
      'sha256Hash': sha256Hash,
      'fileSizeBytes': fileSizeBytes,
      'fileName': fileName,
      'mimeType': mimeType,
      'capturedAt': capturedAt.toUtc().toIso8601String(),
      'attestationTimestamp': attestationTimestamp.toUtc().toIso8601String(),
      'deviceId': deviceId,
      'signature': signature,
      'keyId': keyId,
      'provenanceStatus': provenanceStatus.name,
      'metadata': metadata,
      'burnInApplied': burnInApplied,
      'createdAt': createdAt.toUtc().toIso8601String(),
    };
  }

  factory ReceiptAttestation.fromJson(Map<String, dynamic> json) {
    return ReceiptAttestation(
      id: json['id'] as String,
      receiptId: json['receiptId'] as String,
      transactionId: json['transactionId'] as String?,
      userId: json['userId'] as String? ?? 'default_user',
      sha256Hash: json['sha256Hash'] as String,
      fileSizeBytes: (json['fileSizeBytes'] as num).toInt(),
      fileName: json['fileName'] as String? ?? 'receipt.jpg',
      mimeType: json['mimeType'] as String? ?? 'image/jpeg',
      capturedAt: DateTime.parse(json['capturedAt'] as String).toLocal(),
      attestationTimestamp: DateTime.parse(json['attestationTimestamp'] as String).toLocal(),
      deviceId: json['deviceId'] as String? ?? 'device_local',
      signature: json['signature'] as String,
      keyId: json['keyId'] as String? ?? 'peggy_attest_v1',
      provenanceStatus: ReceiptAttestationStatus.values.firstWhere(
        (e) => e.name == json['provenanceStatus'],
        orElse: () => ReceiptAttestationStatus.attested,
      ),
      metadata: json['metadata'] != null ? Map<String, dynamic>.from(json['metadata'] as Map) : {},
      burnInApplied: json['burnInApplied'] == true || json['burnInApplied'] == 1,
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'receipt_id': receiptId,
      'transaction_id': transactionId,
      'user_id': userId,
      'sha256_hash': sha256Hash,
      'file_size_bytes': fileSizeBytes,
      'file_name': fileName,
      'mime_type': mimeType,
      'captured_at': capturedAt.toUtc().toIso8601String(),
      'attestation_timestamp': attestationTimestamp.toUtc().toIso8601String(),
      'device_id': deviceId,
      'signature': signature,
      'key_id': keyId,
      'provenance_status': provenanceStatus.name,
      'metadata_json': jsonEncode(metadata),
      'burn_in_applied': burnInApplied ? 1 : 0,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  factory ReceiptAttestation.fromMap(Map<String, dynamic> map) {
    Map<String, dynamic> meta = {};
    if (map['metadata_json'] != null && (map['metadata_json'] as String).isNotEmpty) {
      try {
        meta = jsonDecode(map['metadata_json'] as String) as Map<String, dynamic>;
      } catch (_) {}
    }

    return ReceiptAttestation(
      id: map['id'] as String,
      receiptId: map['receipt_id'] as String,
      transactionId: map['transaction_id'] as String?,
      userId: map['user_id'] as String? ?? 'default_user',
      sha256Hash: map['sha256_hash'] as String,
      fileSizeBytes: (map['file_size_bytes'] as num).toInt(),
      fileName: map['file_name'] as String? ?? 'receipt.jpg',
      mimeType: map['mime_type'] as String? ?? 'image/jpeg',
      capturedAt: DateTime.parse(map['captured_at'] as String).toLocal(),
      attestationTimestamp: DateTime.parse(map['attestation_timestamp'] as String).toLocal(),
      deviceId: map['device_id'] as String? ?? 'device_local',
      signature: map['signature'] as String,
      keyId: map['key_id'] as String? ?? 'peggy_attest_v1',
      provenanceStatus: ReceiptAttestationStatus.values.firstWhere(
        (e) => e.name == map['provenance_status'],
        orElse: () => ReceiptAttestationStatus.attested,
      ),
      metadata: meta,
      burnInApplied: map['burn_in_applied'] == 1 || map['burn_in_applied'] == true,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
    );
  }
}

/// Result of verifying an image against its cryptographic receipt attestation.
class AttestationVerificationResult {
  final bool isValid;
  final bool hashMatches;
  final bool signatureMatches;
  final bool timestampValid;
  final String calculatedHash;
  final String expectedHash;
  final String message;
  final Map<String, dynamic> details;

  const AttestationVerificationResult({
    required this.isValid,
    required this.hashMatches,
    required this.signatureMatches,
    required this.timestampValid,
    required this.calculatedHash,
    required this.expectedHash,
    required this.message,
    this.details = const {},
  });

  Map<String, dynamic> toJson() => {
        'isValid': isValid,
        'hashMatches': hashMatches,
        'signatureMatches': signatureMatches,
        'timestampValid': timestampValid,
        'calculatedHash': calculatedHash,
        'expectedHash': expectedHash,
        'message': message,
        'details': details,
      };
}
