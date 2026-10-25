import 'package:dio/dio.dart';
import 'package:peggy/core/network/api_client.dart';
import 'package:peggy/data/models/data_quality_issue.dart';

class DataQualityService {
  final Dio _dio;

  DataQualityService({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  /// Fetches aggregate quality issue count for current user
  Future<DataQualitySummary> fetchSummary() async {
    try {
      final response = await _dio.get('/api/v1/me/data-quality/summary');
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'] as Map<String, dynamic>? ?? {};
        return DataQualitySummary.fromMap(data);
      }
      return const DataQualitySummary();
    } catch (_) {
      return const DataQualitySummary();
    }
  }

  /// Lists user-scoped findings
  Future<List<DataQualityIssue>> fetchIssues({
    String? severity,
    String? status,
    String? query,
    int page = 1,
    int size = 50,
  }) async {
    try {
      final params = <String, dynamic>{
        'page': page,
        'size': size,
      };
      if (severity != null && severity != 'ALL') params['severity'] = severity;
      if (status != null && status != 'ALL') params['status'] = status;
      if (query != null && query.trim().isNotEmpty) params['query'] = query.trim();

      final response = await _dio.get(
        '/api/v1/me/data-quality/issues',
        queryParameters: params,
      );

      if (response.statusCode == 200 && response.data != null) {
        final pageData = response.data['data'] as Map<String, dynamic>?;
        final records = pageData?['records'] as List<dynamic>? ?? [];
        return records
            .map((e) => DataQualityIssue.fromMap(e as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  /// Retrieves issue details and event history
  Future<DataQualityIssue?> fetchIssueDetail(int issueId) async {
    try {
      final response = await _dio.get('/api/v1/me/data-quality/issues/$issueId');
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'] as Map<String, dynamic>;
        return DataQualityIssue.fromMap(data);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Acknowledges an issue (marks it reviewed)
  Future<DataQualityIssue?> acknowledgeIssue(int issueId, {String? note}) async {
    try {
      final response = await _dio.post(
        '/api/v1/me/data-quality/issues/$issueId/acknowledge',
        data: {'note': note},
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'] as Map<String, dynamic>;
        return DataQualityIssue.fromMap(data);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Dismisses an issue (intentional exception or safe to ignore)
  Future<DataQualityIssue?> dismissIssue(int issueId, {String? note}) async {
    try {
      final response = await _dio.post(
        '/api/v1/me/data-quality/issues/$issueId/dismiss',
        data: {'note': note},
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'] as Map<String, dynamic>;
        return DataQualityIssue.fromMap(data);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Triggers on-demand quality audit
  Future<bool> runCheck(String checkCode) async {
    try {
      final response = await _dio.post(
        '/api/v1/me/data-quality/checks/$checkCode/run',
        data: {'scopeType': 'USER'},
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}
