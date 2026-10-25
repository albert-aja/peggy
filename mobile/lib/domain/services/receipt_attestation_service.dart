import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image/image.dart' as img;
import 'package:uuid/uuid.dart';
import 'package:peggy/data/datasources/local/local_receipt_attestation_repository.dart';
import 'package:peggy/domain/models/receipt_attestation.dart';

/// Core service managing offline cryptographic receipt attestations.
///
/// Signs camera receipt photos with local SHA-256 hash stamp and timestamp metadata
/// before cloud upload to guarantee receipt provenance.
class ReceiptAttestationService {
  static const String _keyStorageDeviceKey = 'peggy_attest_device_secret_v1';
  static const String _keyStorageDeviceId = 'peggy_attest_device_id_v1';
  static const String currentKeyId = 'peggy_attest_v1';

  static final ReceiptAttestationService _instance =
      ReceiptAttestationService._internal();

  factory ReceiptAttestationService({
    FlutterSecureStorage? secureStorage,
    IReceiptAttestationRepository? repository,
  }) {
    if (secureStorage != null) _instance._secureStorage = secureStorage;
    if (repository != null) _instance._repository = repository;
    return _instance;
  }

  ReceiptAttestationService._internal();

  FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  IReceiptAttestationRepository _repository = LocalReceiptAttestationRepository();
  final Uuid _uuid = const Uuid();

  // In-memory cache for fast UI retrieval
  final Map<String, ReceiptAttestation> _cacheByReceiptId = {};
  final Map<String, List<ReceiptAttestation>> _cacheByTransactionId = {};

  String? _cachedDeviceSecret;
  String? _cachedDeviceId;

  /// Ensure device secret key and persistent device identifier are loaded or generated.
  Future<void> _ensureDeviceCredentials() async {
    if (_cachedDeviceSecret != null && _cachedDeviceId != null) return;

    try {
      _cachedDeviceSecret = await _secureStorage.read(key: _keyStorageDeviceKey);
      _cachedDeviceId = await _secureStorage.read(key: _keyStorageDeviceId);
    } catch (_) {
      // In-memory or fallback
    }

    if (_cachedDeviceSecret == null || _cachedDeviceSecret!.isEmpty) {
      // Generate 256-bit cryptographically secure random key
      final rand = Random.secure();
      final bytes = List<int>.generate(32, (_) => rand.nextInt(256));
      _cachedDeviceSecret = base64UrlEncode(bytes);
      try {
        await _secureStorage.write(
          key: _keyStorageDeviceKey,
          value: _cachedDeviceSecret,
        );
      } catch (_) {}
    }

    if (_cachedDeviceId == null || _cachedDeviceId!.isEmpty) {
      _cachedDeviceId = 'PEG-DEV-${_uuid.v4().substring(0, 8).toUpperCase()}';
      try {
        await _secureStorage.write(
          key: _keyStorageDeviceId,
          value: _cachedDeviceId,
        );
      } catch (_) {}
    }
  }

  /// Get current persistent device ID.
  Future<String> getDeviceId() async {
    await _ensureDeviceCredentials();
    return _cachedDeviceId!;
  }

  /// Reset or mock keys for testing.
  void setMockCredentials({required String deviceId, required String secretKey}) {
    _cachedDeviceId = deviceId;
    _cachedDeviceSecret = secretKey;
  }

  /// Compute SHA-256 cryptographic digest of raw image bytes.
  String computeSha256(Uint8List bytes) {
    return sha256.convert(bytes).toString();
  }

  /// Signs metadata payload with local device secret using HMAC-SHA256.
  Future<String> _signPayload(String payload) async {
    await _ensureDeviceCredentials();
    final secretBytes = utf8.encode(_cachedDeviceSecret!);
    final hmacSha256 = Hmac(sha256, secretBytes);
    final digest = hmacSha256.convert(utf8.encode(payload));
    return digest.toString();
  }

  /// Generates an offline cryptographic attestation for the given [imageBytes].
  ///
  /// Optionally burns a visual tamper-evident provenance banner into the image if [burnInStamp] is true.
  Future<({ReceiptAttestation attestation, Uint8List imageBytes})> attestReceiptBytes({
    required Uint8List imageBytes,
    required String fileName,
    String? receiptId,
    String? transactionId,
    String userId = 'default_user',
    String mimeType = 'image/jpeg',
    DateTime? capturedAt,
    Map<String, dynamic>? extraMetadata,
    bool burnInStamp = false,
  }) async {
    await _ensureDeviceCredentials();

    final rId = receiptId ?? 'rcpt_${DateTime.now().millisecondsSinceEpoch}_${_uuid.v4().substring(0, 6)}';
    final now = DateTime.now().toUtc();
    final captureTime = capturedAt ?? now;

    // Decode dimensions if possible
    int width = 0;
    int height = 0;
    try {
      final decoded = img.decodeImage(imageBytes);
      if (decoded != null) {
        width = decoded.width;
        height = decoded.height;
      }
    } catch (_) {}

    Uint8List finalBytes = imageBytes;
    bool burnInApplied = false;

    // 1. Calculate raw hash before burn-in (or after if stamping)
    String hash = computeSha256(finalBytes);

    // Initial attestation payload
    final metadata = <String, dynamic>{
      'width': width,
      'height': height,
      'originalSizeBytes': imageBytes.length,
      'mimeType': mimeType,
      'burnInRequested': burnInStamp,
      ...?extraMetadata,
    };

    var attestation = ReceiptAttestation(
      id: _uuid.v4(),
      receiptId: rId,
      transactionId: transactionId,
      userId: userId,
      sha256Hash: hash,
      fileSizeBytes: finalBytes.length,
      fileName: fileName,
      mimeType: mimeType,
      capturedAt: captureTime,
      attestationTimestamp: now,
      deviceId: _cachedDeviceId!,
      signature: '',
      keyId: currentKeyId,
      provenanceStatus: ReceiptAttestationStatus.attested,
      metadata: metadata,
      burnInApplied: false,
      createdAt: now,
    );

    // If visual stamp is requested, burn cryptographic banner and re-hash stamped image
    if (burnInStamp) {
      try {
        final stampedBytes = await burnInAttestationStamp(finalBytes, attestation);
        finalBytes = stampedBytes;
        burnInApplied = true;
        // Re-hash the stamped image
        hash = computeSha256(finalBytes);
        metadata['burnInApplied'] = true;
      } catch (_) {}
    }

    // Sign the final canonical payload
    attestation = attestation.copyWith(
      sha256Hash: hash,
      fileSizeBytes: finalBytes.length,
      burnInApplied: burnInApplied,
      metadata: metadata,
    );
    final signature = await _signPayload(attestation.canonicalSigningPayload);
    attestation = attestation.copyWith(signature: signature);

    // Cache in-memory
    _cacheByReceiptId[rId] = attestation;
    if (transactionId != null && transactionId.isNotEmpty) {
      _cacheByTransactionId.putIfAbsent(transactionId, () => []).add(attestation);
    }

    // Persist to local SQLite repository
    try {
      await _repository.saveAttestation(attestation);
    } catch (_) {}

    return (attestation: attestation, imageBytes: finalBytes);
  }

  /// Attests an image file on the local filesystem.
  Future<({ReceiptAttestation attestation, Uint8List imageBytes})> attestReceiptFile(
    File file, {
    String? receiptId,
    String? transactionId,
    String userId = 'default_user',
    bool burnInStamp = false,
  }) async {
    final bytes = await file.readAsBytes();
    final fileName = file.uri.pathSegments.isNotEmpty ? file.uri.pathSegments.last : 'receipt.jpg';
    final mimeType = fileName.endsWith('.png')
        ? 'image/png'
        : (fileName.endsWith('.webp') ? 'image/webp' : 'image/jpeg');

    final result = await attestReceiptBytes(
      imageBytes: bytes,
      fileName: fileName,
      receiptId: receiptId,
      transactionId: transactionId,
      userId: userId,
      mimeType: mimeType,
      capturedAt: await file.lastModified(),
      burnInStamp: burnInStamp,
    );

    if (burnInStamp) {
      await file.writeAsBytes(result.imageBytes);
    }

    return result;
  }

  /// Verifies the cryptographic integrity and provenance of [imageBytes] against [attestation].
  Future<AttestationVerificationResult> verifyReceiptBytes({
    required Uint8List imageBytes,
    required ReceiptAttestation attestation,
  }) async {
    await _ensureDeviceCredentials();

    // 1. Verify SHA-256 Checksum
    final calculatedHash = computeSha256(imageBytes);
    final hashMatches = (calculatedHash.toLowerCase() == attestation.sha256Hash.toLowerCase());

    // 2. Verify Digital Signature
    final expectedSignature = await _signPayload(attestation.canonicalSigningPayload);
    final signatureMatches = (expectedSignature == attestation.signature);

    // 3. Verify Timestamp Bounds
    final now = DateTime.now().toUtc();
    final isNotTooFarInFuture = attestation.attestationTimestamp.isBefore(now.add(const Duration(minutes: 10)));
    final isAfterEpochBaseline = attestation.attestationTimestamp.isAfter(DateTime.utc(2020, 1, 1));
    final timestampValid = isNotTooFarInFuture && isAfterEpochBaseline;

    final isValid = hashMatches && signatureMatches && timestampValid;

    String message;
    if (!hashMatches) {
      message = 'Cryptographic hash mismatch! Image content was altered post-attestation. Bit drift detected.';
    } else if (!signatureMatches) {
      message = 'Digital signature invalid! Attestation metadata modified or signed with foreign key.';
    } else if (!timestampValid) {
      message = 'Attestation timestamp is outside valid chronological bounds.';
    } else {
      message = 'Cryptographic provenance 100% verified: SHA-256 matches bit-for-bit with valid device signature.';
    }

    return AttestationVerificationResult(
      isValid: isValid,
      hashMatches: hashMatches,
      signatureMatches: signatureMatches,
      timestampValid: timestampValid,
      calculatedHash: calculatedHash,
      expectedHash: attestation.sha256Hash,
      message: message,
      details: {
        'receiptId': attestation.receiptId,
        'deviceId': attestation.deviceId,
        'keyId': attestation.keyId,
        'fileSizeBytes': imageBytes.length,
        'attestationTimestamp': attestation.attestationTimestamp.toIso8601String(),
        'burnInApplied': attestation.burnInApplied,
      },
    );
  }

  /// Burn a high-visibility cryptographic tamper-evident provenance banner into the bottom of [imageBytes].
  Future<Uint8List> burnInAttestationStamp(
    Uint8List imageBytes,
    ReceiptAttestation attestation,
  ) async {
    final image = img.decodeImage(imageBytes);
    if (image == null) return imageBytes;

    final bannerHeight = (image.height * 0.06).clamp(36.0, 72.0).round();
    final yStart = image.height - bannerHeight;

    // Draw dark translucent banner background
    img.fillRect(
      image,
      x1: 0,
      y1: yStart,
      x2: image.width,
      y2: image.height,
      color: img.ColorRgba8(15, 23, 42, 230), // Deep slate blue #0F172A
    );

    // Draw top emerald accent border (3px)
    img.fillRect(
      image,
      x1: 0,
      y1: yStart,
      x2: image.width,
      y2: yStart + 3,
      color: img.ColorRgba8(16, 185, 129, 255), // Emerald #10B981
    );

    // Burn cryptographic metadata text
    final stampText =
        'PEGGY SEAL: SHA256 ${attestation.shortHash} | UTC ${attestation.attestationTimestamp.toIso8601String().substring(0, 19)} | ${attestation.deviceId}';

    img.drawString(
      image,
      stampText,
      font: img.arial14,
      x: 16,
      y: yStart + (bannerHeight ~/ 2) - 7,
      color: img.ColorRgba8(241, 245, 249, 255), // Slate 100
    );

    // Return encoded bytes preserving JPEG or PNG or WebP
    if (attestation.mimeType == 'image/png') {
      return Uint8List.fromList(img.encodePng(image));
    } else if (attestation.mimeType == 'image/webp') {
      return Uint8List.fromList(img.encodeWebP(image, quality: 80));
    } else {
      return Uint8List.fromList(img.encodeJpg(image, quality: 85));
    }
  }

  /// Retrieve an attestation from in-memory cache or local SQLite repository.
  Future<ReceiptAttestation?> getAttestation(String receiptId) async {
    if (_cacheByReceiptId.containsKey(receiptId)) {
      return _cacheByReceiptId[receiptId];
    }
    final dbRecord = await _repository.getByReceiptId(receiptId);
    if (dbRecord != null) {
      _cacheByReceiptId[receiptId] = dbRecord;
    }
    return dbRecord;
  }

  /// Retrieve all attestations linked to a given transaction ID.
  Future<List<ReceiptAttestation>> getAttestationsForTransaction(String transactionId) async {
    if (_cacheByTransactionId.containsKey(transactionId)) {
      return _cacheByTransactionId[transactionId]!;
    }
    final records = await _repository.getByTransactionId(transactionId);
    _cacheByTransactionId[transactionId] = records;
    return records;
  }

  /// Retrieve all receipt attestations for current user.
  Future<List<ReceiptAttestation>> getAllAttestations(String userId) async {
    return _repository.getAllForUser(userId);
  }

  /// Pre-flight cloud upload hook:
  /// Produces signed cryptographic headers to accompany the cloud receipt upload.
  Map<String, String> getCloudUploadHeaders(ReceiptAttestation attestation) {
    return {
      'x-receipt-attestation-id': attestation.id,
      'x-receipt-id': attestation.receiptId,
      'x-receipt-sha256': attestation.sha256Hash,
      'x-receipt-file-size': attestation.fileSizeBytes.toString(),
      'x-receipt-timestamp': attestation.attestationTimestamp.toUtc().toIso8601String(),
      'x-receipt-device-id': attestation.deviceId,
      'x-receipt-signature': attestation.signature,
      'x-receipt-key-id': attestation.keyId,
      'x-receipt-provenance-status': attestation.provenanceStatus.name,
      'x-receipt-burn-in-applied': attestation.burnInApplied ? '1' : '0',
    };
  }

  /// Prepares complete cloud upload manifest JSON payload.
  Map<String, dynamic> buildCloudUploadManifest(ReceiptAttestation attestation) {
    return {
      'attestation': attestation.toJson(),
      'envelope': {
        'headers': getCloudUploadHeaders(attestation),
        'canonicalPayload': attestation.canonicalSigningPayload,
        'verifiedOffline': true,
      },
    };
  }
}
