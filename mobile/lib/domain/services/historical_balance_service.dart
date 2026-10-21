import 'package:dio/dio.dart';
import 'package:intl/intl.dart';
import 'package:peggy/core/network/api_client.dart';
import 'package:peggy/data/models/historical_balance.dart';

/// Domain service for interacting with Historical Balance Tracking endpoints.
class HistoricalBalanceService {
  final Dio _dio;

  HistoricalBalanceService({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  final DateFormat _dateFormat = DateFormat('yyyy-MM-dd');

  /// Fetches a chronological balance series for a single pocket or overall cash balance.
  Future<HistoricalBalanceSeries> fetchHistoricalSeries({
    String? pocketId,
    DateTime? from,
    DateTime? to,
    String interval = 'day',
  }) async {
    final fromDate = from ?? DateTime.now().subtract(const Duration(days: 30));
    final toDate = to ?? DateTime.now();

    final queryParams = {
      'from': _dateFormat.format(fromDate),
      'to': _dateFormat.format(toDate),
      'interval': interval,
    };

    final endpoint = (pocketId != null && pocketId.isNotEmpty)
        ? '/api/v1/pockets/$pocketId/balances/history'
        : '/api/v1/balances/history';

    final response = await _dio.get(
      endpoint,
      queryParameters: queryParams,
    );

    if (response.statusCode == 200 && response.data != null) {
      final data = response.data['data'] as Map<String, dynamic>;
      return HistoricalBalanceSeries.fromJson(data);
    } else {
      throw Exception('Failed to load historical balance series');
    }
  }

  /// Fetches the end-of-day balance for a pocket on a specific date.
  Future<HistoricalBalancePoint> fetchHistoricalBalance({
    required String pocketId,
    required DateTime date,
  }) async {
    final response = await _dio.get(
      '/api/v1/pockets/$pocketId/balances/historical',
      queryParameters: {'date': _dateFormat.format(date)},
    );

    if (response.statusCode == 200 && response.data != null) {
      final data = response.data['data'] as Map<String, dynamic>;
      return HistoricalBalancePoint.fromJson(data);
    } else {
      throw Exception('Failed to load historical balance for date');
    }
  }

  /// Fetches the active opening balance for a pocket, if configured.
  Future<PocketOpeningBalanceModel?> fetchOpeningBalance({
    required String pocketId,
  }) async {
    try {
      final response = await _dio.get('/api/v1/pockets/$pocketId/opening-balance');
      if (response.statusCode == 200 && response.data != null && response.data['data'] != null) {
        return PocketOpeningBalanceModel.fromJson(response.data['data'] as Map<String, dynamic>);
      }
    } catch (_) {
      // Opening balance not configured or network error
    }
    return null;
  }

  /// Establishes or corrects a pocket's opening balance.
  Future<PocketOpeningBalanceModel> saveOpeningBalance({
    required String pocketId,
    required double amount,
    required String currency,
    required DateTime effectiveDate,
    String? notes,
  }) async {
    final payload = {
      'pocketId': pocketId,
      'amount': amount,
      'currency': currency,
      'effectiveDate': _dateFormat.format(effectiveDate),
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    };

    final response = await _dio.post(
      '/api/v1/pockets/$pocketId/opening-balance',
      data: payload,
    );

    if (response.statusCode == 200 && response.data != null) {
      final data = response.data['data'] as Map<String, dynamic>;
      return PocketOpeningBalanceModel.fromJson(data);
    } else {
      throw Exception('Failed to save opening balance');
    }
  }

  /// Requests a snapshot rebuild for a pocket.
  Future<void> triggerSnapshotRebuild({
    required String pocketId,
    DateTime? from,
    DateTime? to,
  }) async {
    final payload = {
      'pocketId': pocketId,
      if (from != null) 'fromDate': _dateFormat.format(from),
      if (to != null) 'toDate': _dateFormat.format(to),
    };

    await _dio.post(
      '/api/v1/pockets/$pocketId/balances/rebuild',
      data: payload,
    );
  }
}
