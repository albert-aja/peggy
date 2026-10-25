import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

/// Stable per-install device identity used by the multi-device session manager.
///
/// The id is generated once, kept in secure storage and sent to the gateway as
/// `X-Device-Id` so a session can be revoked remotely.
class DeviceIdentity {
  static final DeviceIdentity _instance = DeviceIdentity._internal();
  factory DeviceIdentity() => _instance;
  DeviceIdentity._internal();

  static const String _storageKey = 'peggy_device_id';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  String? _cachedId;

  /// Synchronous accessor, null until [load] completed.
  String? get cachedId => _cachedId;

  Future<String> load() async {
    if (_cachedId != null) return _cachedId!;
    try {
      var id = await _storage.read(key: _storageKey);
      if (id == null || id.isEmpty) {
        id = const Uuid().v4();
        await _storage.write(key: _storageKey, value: id);
      }
      _cachedId = id;
    } catch (_) {
      // Secure storage unavailable: fall back to a per-process id.
      _cachedId ??= const Uuid().v4();
    }
    return _cachedId!;
  }

  String get platform {
    if (kIsWeb) return 'WEB';
    if (Platform.isAndroid) return 'ANDROID';
    if (Platform.isIOS) return 'IOS';
    if (Platform.isWindows) return 'WINDOWS';
    if (Platform.isMacOS) return 'MACOS';
    if (Platform.isLinux) return 'LINUX';
    return 'UNKNOWN';
  }

  String get deviceName {
    final p = platform;
    final label = p[0] + p.substring(1).toLowerCase();
    return 'Peggy on $label';
  }
}
