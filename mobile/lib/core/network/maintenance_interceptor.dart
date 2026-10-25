import 'package:dio/dio.dart';
import 'package:peggy/domain/services/maintenance_mode_service.dart';

/// Interceptor that captures HTTP 503 Service Unavailable responses
/// emitted by the API Gateway during scheduled maintenance windows,
/// parsing the custom user-facing banner payload and updating [MaintenanceModeService].
class MaintenanceInterceptor extends Interceptor {
  final MaintenanceModeService maintenanceService;

  MaintenanceInterceptor({MaintenanceModeService? service})
      : maintenanceService = service ?? MaintenanceModeService();

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response?.statusCode == 503) {
      final data = err.response?.data;
      if (data is Map<String, dynamic>) {
        final inner = data['data'];
        if (data['maintenance'] == true ||
            (inner is Map<String, dynamic> && inner['maintenance'] == true)) {
          maintenanceService.updateFromPayload(data);
        }
      }
    }
    handler.next(err);
  }
}
