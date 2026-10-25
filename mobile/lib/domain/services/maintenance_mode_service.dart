import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:peggy/data/models/maintenance_mode_info.dart';
import 'package:peggy/supabase_options.dart';

/// Client-side service managing mobile gateway scheduled maintenance state.
/// Reactively notifies UI layers when 503 maintenance payloads are returned or status is polled.
class MaintenanceModeService {
  static final MaintenanceModeService _instance = MaintenanceModeService._internal();

  factory MaintenanceModeService() => _instance;

  MaintenanceModeService._internal();

  final ValueNotifier<MaintenanceModeInfo?> activeMaintenanceNotifier =
      ValueNotifier<MaintenanceModeInfo?>(null);

  /// Current maintenance information, or null if system is operating normally.
  MaintenanceModeInfo? get currentInfo => activeMaintenanceNotifier.value;

  /// Whether the app is currently in maintenance mode.
  bool get isMaintenanceActive =>
      activeMaintenanceNotifier.value != null && activeMaintenanceNotifier.value!.enabled;

  /// Updates maintenance state from incoming HTTP 503 or probe payload.
  void updateFromPayload(Map<String, dynamic> payload) {
    Map<String, dynamic> data = payload;
    if (payload.containsKey('data') && payload['data'] is Map<String, dynamic>) {
      data = payload['data'] as Map<String, dynamic>;
    }

    final info = MaintenanceModeInfo.fromJson(data);
    activeMaintenanceNotifier.value = info;
  }

  /// Sets or clears maintenance mode explicitly.
  void setMaintenance(MaintenanceModeInfo? info) {
    activeMaintenanceNotifier.value = info;
  }

  /// Clears active maintenance mode (e.g., when server comes back online).
  void clear() {
    activeMaintenanceNotifier.value = null;
  }

  /// Proactively checks the gateway maintenance status endpoint without needing an authenticated session.
  Future<MaintenanceModeInfo?> checkServerStatus({Dio? client}) async {
    final dio = client ??
        Dio(
          BaseOptions(
            baseUrl: getApiBaseUrl(),
            connectTimeout: const Duration(seconds: 5),
            receiveTimeout: const Duration(seconds: 5),
          ),
        );

    try {
      final response = await dio.get('/api/v1/gateway/maintenance/status');
      if (response.statusCode == 200 && response.data != null) {
        final body = response.data;
        if (body is Map<String, dynamic>) {
          final data = body['data'] is Map<String, dynamic>
              ? body['data'] as Map<String, dynamic>
              : body;
          final info = MaintenanceModeInfo.fromJson(data);
          if (info.enabled) {
            activeMaintenanceNotifier.value = info;
            return info;
          } else {
            clear();
            return info;
          }
        }
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 503 && e.response?.data is Map<String, dynamic>) {
        updateFromPayload(e.response!.data as Map<String, dynamic>);
        return currentInfo;
      }
    } catch (_) {
      // Offline / network failure handled separately
    }
    return currentInfo;
  }
}
