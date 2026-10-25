import 'package:dio/dio.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:peggy/supabase_options.dart';
import 'package:peggy/core/security/device_identity.dart';
import 'package:peggy/core/network/maintenance_interceptor.dart';

import 'package:peggy/core/services/timezone_service.dart';

/// HTTP client for the Peggy Go backend.
///
/// Automatically attaches the current Supabase access token as a
/// Bearer token on every request.  If the token is missing (user not
/// signed in) the request is still sent but will likely be rejected
/// by the backend with 401.
class ApiClient {
  static final ApiClient _instance = ApiClient._internal();

  late final Dio _dio;

  factory ApiClient() => _instance;

  ApiClient._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: getApiBaseUrl(),
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    _dio.interceptors.add(MaintenanceInterceptor());
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          try {
            final session = Supabase.instance.client.auth.currentSession;
            if (session != null) {
              options.headers['Authorization'] = 'Bearer ${session.accessToken}';
            }
          } catch (_) {}
          try {
            options.headers['X-Device-Id'] = await DeviceIdentity().load();
          } catch (_) {}
          try {
            options.headers['X-Timezone'] = await TimezoneService().getTimezone();
          } catch (_) {}
          handler.next(options);
        },
        onError: (DioException err, handler) {
          handler.next(err);
        },
      ),
    );
  }

  Dio get dio => _dio;
}
