import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:crypto/crypto.dart';
import 'package:image/image.dart' as img;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_receipt_attestation_repository.dart';
import 'package:peggy/domain/models/receipt_attestation.dart';
import 'package:peggy/domain/services/receipt_attestation_service.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    await AppDatabase().initInMemory();
  });

  tearDown(() async {
    await AppDatabase().close();
  });

  group('Offline Cryptographic Receipt Attestation Service Tests', () {
    test('Calculates deterministic SHA-256 hash matching crypto library', () async {
      final service = ReceiptAttestationService();
      service.setMockCredentials(deviceId: 'PEG-DEV-TEST01', secretKey: 'secret_test_key_123456');

      final sampleBytes = Uint8List.fromList(utf8.encode('Peggy Receipt Photo Binary Content 2026'));
      final expectedSha256 = sha256.convert(sampleBytes).toString();

      final result = await service.attestReceiptBytes(
        imageBytes: sampleBytes,
        fileName: 'starbucks_receipt.jpg',
        userId: 'user_1',
      );

      expect(result.attestation.sha256Hash, equals(expectedSha256));
      expect(result.attestation.fileSizeBytes, equals(sampleBytes.length));
      expect(result.attestation.deviceId, equals('PEG-DEV-TEST01'));
      expect(result.attestation.signature, isNotEmpty);
      expect(result.attestation.provenanceStatus, equals(ReceiptAttestationStatus.attested));
    });

    test('Cryptographic verification succeeds for untampered receipt bytes', () async {
      final service = ReceiptAttestationService();
      service.setMockCredentials(deviceId: 'PEG-DEV-TEST01', secretKey: 'secret_test_key_123456');

      final sampleBytes = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);

      final result = await service.attestReceiptBytes(
        imageBytes: sampleBytes,
        fileName: 'kopi_kenangan.jpg',
        userId: 'user_1',
      );

      final verification = await service.verifyReceiptBytes(
        imageBytes: sampleBytes,
        attestation: result.attestation,
      );

      expect(verification.isValid, isTrue);
      expect(verification.hashMatches, isTrue);
      expect(verification.signatureMatches, isTrue);
      expect(verification.timestampValid, isTrue);
      expect(verification.message, contains('100% verified'));
    });

    test('Cryptographic verification fails when single byte is tampered (bit drift)', () async {
      final service = ReceiptAttestationService();
      service.setMockCredentials(deviceId: 'PEG-DEV-TEST01', secretKey: 'secret_test_key_123456');

      final originalBytes = Uint8List.fromList([10, 20, 30, 40, 50, 60]);
      final tamperedBytes = Uint8List.fromList([10, 20, 31, 40, 50, 60]); // 30 changed to 31

      final result = await service.attestReceiptBytes(
        imageBytes: originalBytes,
        fileName: 'tamper_test.jpg',
        userId: 'user_1',
      );

      final verification = await service.verifyReceiptBytes(
        imageBytes: tamperedBytes,
        attestation: result.attestation,
      );

      expect(verification.isValid, isFalse);
      expect(verification.hashMatches, isFalse);
      expect(verification.message, contains('hash mismatch'));
    });

    test('Cryptographic verification fails when metadata signature is forged or invalid', () async {
      final service = ReceiptAttestationService();
      service.setMockCredentials(deviceId: 'PEG-DEV-TEST01', secretKey: 'secret_test_key_123456');

      final sampleBytes = Uint8List.fromList([55, 66, 77, 88]);
      final result = await service.attestReceiptBytes(
        imageBytes: sampleBytes,
        fileName: 'signed_test.jpg',
        userId: 'user_1',
      );

      // Forged signature
      final forgedAttestation = result.attestation.copyWith(signature: 'forged_invalid_signature');

      final verification = await service.verifyReceiptBytes(
        imageBytes: sampleBytes,
        attestation: forgedAttestation,
      );

      expect(verification.isValid, isFalse);
      expect(verification.signatureMatches, isFalse);
      expect(verification.message, contains('Digital signature invalid'));
    });

    test('Visual burn-in stamps image with cryptographic banner and valid hash', () async {
      final service = ReceiptAttestationService();
      service.setMockCredentials(deviceId: 'PEG-DEV-TEST01', secretKey: 'secret_test_key_123456');

      // Create synthetic image
      final testImg = img.Image(width: 400, height: 600);
      img.fill(testImg, color: img.ColorRgb8(240, 240, 240));
      final rawBytes = Uint8List.fromList(img.encodeJpg(testImg));

      final result = await service.attestReceiptBytes(
        imageBytes: rawBytes,
        fileName: 'receipt_with_stamp.jpg',
        burnInStamp: true,
      );

      expect(result.attestation.burnInApplied, isTrue);
      expect(result.imageBytes.length, greaterThan(0));

      // Decode stamped image and check it is decodable
      final stamped = img.decodeImage(result.imageBytes);
      expect(stamped, isNotNull);
      expect(stamped!.width, equals(400));
      expect(stamped.height, equals(600));

      // Verification on the stamped bytes passes
      final verification = await service.verifyReceiptBytes(
        imageBytes: result.imageBytes,
        attestation: result.attestation,
      );
      expect(verification.isValid, isTrue);
    });

    test('Persists and queries attestations via LocalReceiptAttestationRepository', () async {
      final repo = LocalReceiptAttestationRepository();
      final service = ReceiptAttestationService(repository: repo);
      service.setMockCredentials(deviceId: 'PEG-DEV-TEST01', secretKey: 'secret_test_key_123456');

      final bytes = Uint8List.fromList([100, 101, 102]);
      final result = await service.attestReceiptBytes(
        imageBytes: bytes,
        fileName: 'db_test.jpg',
        transactionId: 'tx_abc_123',
        userId: 'user_99',
      );

      final fetched = await repo.getByReceiptId(result.attestation.receiptId);
      expect(fetched, isNotNull);
      expect(fetched!.sha256Hash, equals(result.attestation.sha256Hash));
      expect(fetched.transactionId, equals('tx_abc_123'));
      expect(fetched.userId, equals('user_99'));

      final txAttests = await service.getAttestationsForTransaction('tx_abc_123');
      expect(txAttests.length, equals(1));
      expect(txAttests.first.receiptId, equals(result.attestation.receiptId));

      final count = await repo.getAttestationCount('user_99');
      expect(count, equals(1));
    });

    test('Pre-flight cloud upload headers and manifest contain required provenance proofs', () async {
      final service = ReceiptAttestationService();
      service.setMockCredentials(deviceId: 'PEG-DEV-DEVICE99', secretKey: 'secret_test_key_123456');

      final bytes = Uint8List.fromList([9, 8, 7, 6]);
      final result = await service.attestReceiptBytes(
        imageBytes: bytes,
        fileName: 'cloud_upload.jpg',
        userId: 'user_1',
      );

      final headers = service.getCloudUploadHeaders(result.attestation);
      expect(headers['x-receipt-sha256'], equals(result.attestation.sha256Hash));
      expect(headers['x-receipt-device-id'], equals('PEG-DEV-DEVICE99'));
      expect(headers['x-receipt-signature'], equals(result.attestation.signature));
      expect(headers['x-receipt-key-id'], equals('peggy_attest_v1'));

      final manifest = service.buildCloudUploadManifest(result.attestation);
      expect(manifest['attestation'], isNotNull);
      expect(manifest['envelope']['verifiedOffline'], isTrue);
    });
  });
}
