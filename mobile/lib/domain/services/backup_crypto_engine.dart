import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;

/// Custom exception thrown when decryption fails due to invalid passphrase or bad signature.
class BackupDecryptionException implements Exception {
  final String message;
  const BackupDecryptionException(this.message);

  @override
  String toString() => 'BackupDecryptionException: $message';
}

/// AES-256 cryptographic engine with PBKDF2-HMAC-SHA256 key derivation
/// and HMAC-SHA256 tamper-proof container verification.
class BackupCryptoEngine {
  static const String magicHeader = 'PEGGY_ENC_BACKUP_V1';
  static const int defaultIterations = 10000;
  static const int keyLengthBytes = 32; // 256 bits for AES-256
  static const int ivLengthBytes = 16;  // 128 bits for AES CBC

  /// Generate cryptographically secure random bytes
  static Uint8List generateRandomBytes(int length) {
    final random = Random.secure();
    final bytes = Uint8List(length);
    for (int i = 0; i < length; i++) {
      bytes[i] = random.nextInt(256);
    }
    return bytes;
  }

  /// Derive 32-byte AES key and 32-byte HMAC key using PBKDF2-HMAC-SHA256
  static Uint8List pbkdf2Derive({
    required String passphrase,
    required Uint8List salt,
    int iterations = defaultIterations,
    int derivedKeyLength = 64, // 32 bytes AES key + 32 bytes HMAC key
  }) {
    final passwordBytes = utf8.encode(passphrase);
    final numBlocks = (derivedKeyLength / 32).ceil();
    final output = BytesBuilder(copy: false);

    for (int blockIndex = 1; blockIndex <= numBlocks; blockIndex++) {
      // salt || INT_32_BE(blockIndex)
      final saltPlusBlock = Uint8List(salt.length + 4);
      saltPlusBlock.setRange(0, salt.length, salt);
      final byteData = ByteData.sublistView(saltPlusBlock, salt.length);
      byteData.setUint32(0, blockIndex, Endian.big);

      var hmac = Hmac(sha256, passwordBytes);
      var u = hmac.convert(saltPlusBlock).bytes;
      var t = Uint8List.fromList(u);

      for (int iter = 1; iter < iterations; iter++) {
        u = hmac.convert(u).bytes;
        for (int b = 0; b < 32; b++) {
          t[b] ^= u[b];
        }
      }
      output.add(t);
    }

    final fullBytes = output.takeBytes();
    return Uint8List.sublistView(fullBytes, 0, derivedKeyLength);
  }

  /// Encrypt plaintext string using AES-256-CBC with PKCS7 padding
  /// Returns standard JSON container string with magic header, salt, IV, HMAC, and ciphertext.
  static String encryptContainer({
    required String plaintext,
    required String passphrase,
    String? hint,
    Map<String, dynamic>? unencryptedMetadata,
    int iterations = defaultIterations,
  }) {
    if (passphrase.trim().isEmpty) {
      throw ArgumentError('Passphrase cannot be empty');
    }

    // 1. Generate salt and random IV
    final salt = generateRandomBytes(32);
    final ivBytes = generateRandomBytes(ivLengthBytes);

    // 2. Derive 64 bytes: 32 bytes AES-256 key + 32 bytes HMAC key
    final derived = pbkdf2Derive(
      passphrase: passphrase,
      salt: salt,
      iterations: iterations,
      derivedKeyLength: 64,
    );
    final aesKeyBytes = Uint8List.sublistView(derived, 0, 32);
    final hmacKeyBytes = Uint8List.sublistView(derived, 32, 64);

    // 3. Encrypt with AES-256-CBC
    final key = enc.Key(aesKeyBytes);
    final iv = enc.IV(ivBytes);
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc, padding: 'PKCS7'));
    final encrypted = encrypter.encrypt(plaintext, iv: iv);
    final ciphertextBase64 = encrypted.base64;

    // 4. Compute HMAC-SHA256 authentication tag over (magic + salt + iv + ciphertext)
    final macMessage = utf8.encode('$magicHeader|${base64Encode(salt)}|${base64Encode(ivBytes)}|$ciphertextBase64');
    final hmacSha256 = Hmac(sha256, hmacKeyBytes);
    final authTag = hmacSha256.convert(macMessage).toString();

    // 5. Build envelope container
    final containerMap = <String, dynamic>{
      'magic': magicHeader,
      'cipher': 'AES-256-CBC',
      'kdf': 'PBKDF2-HMAC-SHA256',
      'iterations': iterations,
      'salt': base64Encode(salt),
      'iv': base64Encode(ivBytes),
      'ciphertext': ciphertextBase64,
      'hmac': authTag,
      'hint': hint,
      'metadata': unencryptedMetadata ?? {},
      'created_at': DateTime.now().toUtc().toIso8601String(),
    };

    return jsonEncode(containerMap);
  }

  /// Decrypt container string using passphrase
  /// Throws [BackupDecryptionException] if passphrase is wrong or payload is corrupted.
  static String decryptContainer({
    required String containerJson,
    required String passphrase,
  }) {
    if (passphrase.trim().isEmpty) {
      throw const BackupDecryptionException('Passphrase cannot be empty');
    }

    Map<String, dynamic> container;
    try {
      container = jsonDecode(containerJson) as Map<String, dynamic>;
    } catch (e) {
      throw const BackupDecryptionException('Malformed backup file format. Not valid JSON.');
    }

    if (container['magic'] != magicHeader) {
      throw const BackupDecryptionException('Invalid backup format: missing Peggy backup magic header.');
    }

    final saltBase64 = container['salt'] as String?;
    final ivBase64 = container['iv'] as String?;
    final ciphertextBase64 = container['ciphertext'] as String?;
    final expectedHmac = container['hmac'] as String?;
    final iterations = (container['iterations'] as num?)?.toInt() ?? defaultIterations;

    if (saltBase64 == null || ivBase64 == null || ciphertextBase64 == null || expectedHmac == null) {
      throw const BackupDecryptionException('Corrupted backup container: missing cryptographic fields.');
    }

    final salt = base64Decode(saltBase64);
    final ivBytes = base64Decode(ivBase64);

    // 1. Derive keys
    final derived = pbkdf2Derive(
      passphrase: passphrase,
      salt: salt,
      iterations: iterations,
      derivedKeyLength: 64,
    );
    final aesKeyBytes = Uint8List.sublistView(derived, 0, 32);
    final hmacKeyBytes = Uint8List.sublistView(derived, 32, 64);

    // 2. Verify HMAC integrity before decryption (constant-time verification to avoid timing attacks)
    final macMessage = utf8.encode('$magicHeader|$saltBase64|$ivBase64|$ciphertextBase64');
    final hmacSha256 = Hmac(sha256, hmacKeyBytes);
    final calculatedHmac = hmacSha256.convert(macMessage).toString();

    if (!_constantTimeEquals(calculatedHmac, expectedHmac)) {
      throw const BackupDecryptionException('Authentication failed: Incorrect passphrase or tampered backup data.');
    }

    // 3. Decrypt AES-256-CBC
    try {
      final key = enc.Key(aesKeyBytes);
      final iv = enc.IV(ivBytes);
      final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc, padding: 'PKCS7'));
      return encrypter.decrypt64(ciphertextBase64, iv: iv);
    } catch (e) {
      throw BackupDecryptionException('Decryption error: ${e.toString()}');
    }
  }

  /// Inspect container metadata without decrypting payload
  static Map<String, dynamic> inspectHeader(String containerJson) {
    try {
      final container = jsonDecode(containerJson) as Map<String, dynamic>;
      if (container['magic'] != magicHeader) {
        throw const FormatException('Not a valid Peggy encrypted backup');
      }
      return {
        'magic': container['magic'],
        'cipher': container['cipher'],
        'kdf': container['kdf'],
        'iterations': container['iterations'],
        'hint': container['hint'],
        'createdAt': container['created_at'],
        'metadata': container['metadata'] ?? {},
      };
    } catch (e) {
      throw FormatException('Failed to inspect backup header: $e');
    }
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    int result = 0;
    for (int i = 0; i < a.length; i++) {
      result |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return result == 0;
  }
}
