import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:bcrypt/bcrypt.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/utils/Helper.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  late final LocalAuthentication _localAuth;
  late final FlutterSecureStorage _secureStorage;
  late final supabase = Supabase.instance.client;

  factory AuthService() {
    return _instance;
  }

  AuthService._internal() {
    _localAuth = LocalAuthentication();
    _secureStorage = const FlutterSecureStorage();
  }

  /// Check if biometric is available on device
  Future<bool> isBiometricAvailable() async {
    try {
      final isDeviceSupported =
          await _localAuth.canCheckBiometrics ||
          await _localAuth.isDeviceSupported();
      return isDeviceSupported;
    } catch (e) {
      return false;
    }
  }

  /// Get list of available biometrics
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } catch (e) {
      return [];
    }
  }

  /// Authenticate with biometric
  Future<bool> authenticate({
    String localizedReason = 'Please authenticate to access your wallet',
    bool biometricOnly = true,
  }) async {
    try {
      final isDeviceSupported = await _localAuth.canCheckBiometrics;

      if (!isDeviceSupported) {
        return false;
      }

      final isAuthenticated = await _localAuth.authenticate(
        localizedReason: localizedReason,
        biometricOnly: biometricOnly,
        persistAcrossBackgrounding: true,
      );

      return isAuthenticated;
    } catch (e) {
      return false;
    }
  }

  Future<void> savePIN(String userId, String pin) async {
    final hash = await compute(Helper.hashText, pin);

    // Save locally
    await _secureStorage.write(
      key: 'pin_hash_$userId',
      value: hash,
    );

    // Save to Supabase
    await supabase.from('users').upsert({
      'id': userId,
      'pin_hash': hash,
    });
  }

  bool _checkPin(Map<String, String> data) {
    return BCrypt.checkpw(data['pin']!, data['hash']!);
  }

  /// Verify PIN (fast + safe + offline-first)
  Future<bool> verifyPIN(String pin, String userId) async {
    // 1. Check local secure storage first for instant offline validation
    try {
      final localHash = await _secureStorage.read(key: 'pin_hash_$userId');
      if (localHash != null && localHash.isNotEmpty) {
        return await compute(_checkPin, {
          'pin': pin,
          'hash': localHash,
        });
      }
    } catch (_) {}

    // 2. Fallback to Supabase and cache locally
    try {
      final response = await supabase
          .from('users')
          .select('pin_hash')
          .eq('id', userId)
          .maybeSingle();

      if (response == null || response['pin_hash'] == null) {
        return false;
      }

      final hash = response['pin_hash'] as String;
      try {
        await _secureStorage.write(key: 'pin_hash_$userId', value: hash);
      } catch (_) {}

      return await compute(_checkPin, {
        'pin': pin,
        'hash': hash,
      });
    } catch (_) {
      return false;
    }
  }

  /// Check if PIN is set for user
  Future<bool> isPINSet(String userId) async {
    try {
      final localHash = await _secureStorage.read(key: 'pin_hash_$userId');
      if (localHash != null && localHash.isNotEmpty) return true;
      final savedPin = await _secureStorage.read(key: 'pin_$userId');
      if (savedPin != null && savedPin.isNotEmpty) return true;

      final response = await supabase
          .from('users')
          .select('pin_hash')
          .eq('id', userId)
          .maybeSingle();
      if (response != null && response['pin_hash'] != null) {
        await _secureStorage.write(key: 'pin_hash_$userId', value: response['pin_hash'] as String);
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<bool> checkUserExist(String email) async {
    final user = await supabase
        .from('users')
        .select('id')
        .eq('email', email)
        .maybeSingle();

    return user != null;
  }

  Future<void> restorePinIfNeeded(String userId) async {
    final local = await _secureStorage.read(
      key: 'pin_hash_$userId',
    );

    if (local == null) {
      final res = await supabase
          .from('users')
          .select('pin_hash')
          .eq('id', userId)
          .maybeSingle();

      if (res != null && res['pin_hash'] != null) {
        await _secureStorage.write(
          key: 'pin_hash_$userId',
          value: res['pin_hash'],
        );
      }
    }
  }

  int _failedAttempts = 0;
  DateTime? _lockUntil;

  Future<bool> verifyWithProtection(String pin, String userId) async {
    if (_lockUntil != null && DateTime.now().isBefore(_lockUntil!)) {
      throw Exception('Too many attempts. Try later.');
    }

    final isValid = await verifyPIN(pin, userId);

    if (!isValid) {
      _failedAttempts++;

      if (_failedAttempts >= 5) {
        _lockUntil = DateTime.now().add(Duration(minutes: 1));
        _failedAttempts = 0;
      }
    } else {
      _failedAttempts = 0;
    }

    return isValid;
  }

  /// Save last logged-in user
  Future<void> saveLastUser(String userId, String email) async {
    try {
      await _secureStorage.write(key: 'last_user_id', value: userId);
      await _secureStorage.write(key: 'last_user_email', value: email);
    } catch (e) {
      throw Exception('Failed to save user info: $e');
    }
  }

  /// Get last logged-in user
  Future<Map<String, String?>> getLastUser() async {
    try {
      final userId = await _secureStorage.read(key: 'last_user_id');
      final email = await _secureStorage.read(key: 'last_user_email');
      return {'userId': userId, 'email': email};
    } catch (e) {
      return {};
    }
  }

  /// Clear last user
  Future<void> clearLastUser() async {
    try {
      await _secureStorage.delete(key: 'last_user_id');
      await _secureStorage.delete(key: 'last_user_email');
    } catch (e) {
      throw Exception('Failed to clear user info: $e');
    }
  }

  /// Enable biometric for user
  Future<void> enableBiometric(String userId) async {
    try {
      await _secureStorage.write(
        key: 'biometric_enabled_$userId',
        value: 'true',
      );

      await supabase.from('users').upsert({
        'id': userId,
        'biometric_enabled': true,
      });
    } catch (e) {
      throw Exception('Failed to enable biometric: $e');
    }
  }

  /// Check if biometric is enabled for user
  Future<bool> isBiometricEnabled(String userId) async {
    try {
      var enabled = await _secureStorage.read(
        key: 'biometric_enabled_$userId',
      );

      if (enabled != 'true') {
        final response = await supabase
            .from('users')
            .select('biometric_enabled')
            .eq('id', userId)
            .maybeSingle();

        if (response != null && response['biometric_enabled'] == true) {
          await _secureStorage.write(
            key: 'biometric_enabled_$userId',
            value: 'true',
          );
          enabled = 'true';
        }
      }

      return enabled == 'true';
    } catch (e) {
      return false;
    }
  }
}
