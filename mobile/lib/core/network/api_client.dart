import 'package:dio/dio.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:peggy/supabase_options.dart';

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

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final session = Supabase.instance.client.auth.currentSession;
          if (session != null) {
            options.headers['Authorization'] = 'Bearer ${session.accessToken}';
          }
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
