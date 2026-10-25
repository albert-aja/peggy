import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:peggy/core/network/api_client.dart';
import 'package:peggy/core/security/device_identity.dart';

/// A device signed in to the user's account.
class DeviceSession {
  final String deviceId;
  final String deviceName;
  final String platform;
  final String ip;
  final DateTime createdAt;
  final DateTime lastActiveAt;
  final bool isCurrent;

  const DeviceSession({
    required this.deviceId,
    required this.deviceName,
    required this.platform,
    required this.ip,
    required this.createdAt,
    required this.lastActiveAt,
    required this.isCurrent,
  });

  factory DeviceSession.fromJson(Map<String, dynamic> json) {
    DateTime ms(dynamic v) =>
        DateTime.fromMillisecondsSinceEpoch((v as num?)?.toInt() ?? 0);
    return DeviceSession(
      deviceId: (json['deviceId'] ?? '').toString(),
      deviceName: (json['deviceName'] ?? 'Unknown device').toString(),
      platform: (json['platform'] ?? 'UNKNOWN').toString(),
      ip: (json['ip'] ?? '').toString(),
      createdAt: ms(json['createdAt']),
      lastActiveAt: ms(json['lastActiveAt']),
      isCurrent: json['current'] == true,
    );
  }
}

/// Multi-device session manager client: register this device, list devices
/// and revoke sessions remotely (enforced by the API gateway).
class DeviceSessionService {
  static final DeviceSessionService _instance = DeviceSessionService._internal();
  factory DeviceSessionService() => _instance;
  DeviceSessionService._internal() : _dio = ApiClient().dio;

  final Dio _dio;

  /// Register or heartbeat the current device. Returns false when this
  /// device session was revoked remotely (caller should sign out).
  Future<bool> registerCurrentDevice() async {
    final identity = DeviceIdentity();
    try {
      await _dio.post('/security/sessions', data: {
        'deviceId': await identity.load(),
        'deviceName': identity.deviceName,
        'platform': identity.platform,
      });
      return true;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) return false;
      debugPrint('Device session register failed: ${e.message}');
      return true; // network problems must not log the user out
    }
  }

  Future<List<DeviceSession>> listSessions() async {
    final response = await _dio.get<Map<String, dynamic>>('/security/sessions');
    final data = (response.data?['data'] as List?) ?? const [];
    return data
        .whereType<Map>()
        .map((m) => DeviceSession.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  Future<void> revokeSession(String deviceId) async {
    await _dio.delete('/security/sessions/${Uri.encodeComponent(deviceId)}');
  }

  /// Revoke every device except the current one. Returns revoked count.
  Future<int> revokeOtherSessions() async {
    final response =
        await _dio.delete<Map<String, dynamic>>('/security/sessions');
    final data = response.data?['data'];
    return data is Map ? ((data['revoked'] as num?)?.toInt() ?? 0) : 0;
  }
}
