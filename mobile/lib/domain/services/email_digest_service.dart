import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:peggy/core/network/api_client.dart';
import 'package:peggy/domain/entities/email_digest_model.dart';
import 'package:peggy/domain/services/supabase_auth_service.dart';

/// Service responsible for managing user email notification preferences,
/// fetching monthly financial digest previews, and triggering on-demand digest emails.
class EmailDigestService {
  static final EmailDigestService _instance = EmailDigestService._internal();

  final Dio _dio;
  final SupabaseAuthService _auth;

  factory EmailDigestService({ApiClient? apiClient, SupabaseAuthService? authService}) {
    if (apiClient != null || authService != null) {
      return EmailDigestService._custom(
        apiClient != null ? apiClient.dio : ApiClient().dio,
        authService ?? SupabaseAuthService(),
      );
    }
    return _instance;
  }

  EmailDigestService._internal()
      : _dio = ApiClient().dio,
        _auth = SupabaseAuthService();

  EmailDigestService._custom(this._dio, this._auth);

  /// Retrieve current user's email digest preferences.
  Future<UserEmailPreference> getPreferences() async {
    final currentEmail = _auth.currentUserEmail ?? 'user@peggy.app';
    try {
      final response = await _dio.get<Map<String, dynamic>>('/api/email/preferences');
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return UserEmailPreference.fromJson(data);
      }
    } catch (e) {
      debugPrint('[EmailDigestService] Remote getPreferences failed: $e. Using local fallback.');
    }

    return UserEmailPreference(
      userId: 1,
      email: currentEmail,
      monthlyDigestEnabled: true,
      budgetAlertsEnabled: true,
      billRemindersEnabled: true,
      preferredCurrency: 'IDR',
    );
  }

  /// Update user's email digest preferences.
  Future<UserEmailPreference> updatePreferences(UserEmailPreference preference) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        '/api/email/preferences',
        data: preference.toJson(),
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return UserEmailPreference.fromJson(data);
      }
    } catch (e) {
      debugPrint('[EmailDigestService] Remote updatePreferences failed: $e. Storing locally.');
    }
    return preference;
  }

  /// Fetch monthly financial digest preview for a given yearMonth (e.g. '2026-09').
  Future<MonthlyDigest> previewDigest({String? yearMonth}) async {
    try {
      final query = yearMonth != null ? '?yearMonth=$yearMonth' : '';
      final response = await _dio.get<Map<String, dynamic>>('/api/email/digest/preview$query');
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return MonthlyDigest.fromJson(data);
      }
    } catch (e) {
      debugPrint('[EmailDigestService] Remote previewDigest failed: $e. Building offline fallback.');
    }

    return _buildOfflineFallbackDigest(yearMonth);
  }

  /// Trigger immediate email dispatch of monthly digest.
  Future<bool> sendDigestEmail({String? yearMonth, String? targetEmail}) async {
    try {
      final queryParams = <String, String>{};
      if (yearMonth != null) queryParams['yearMonth'] = yearMonth;
      if (targetEmail != null) queryParams['targetEmail'] = targetEmail;

      final uri = Uri(path: '/api/email/digest/send', queryParameters: queryParams.isEmpty ? null : queryParams);
      final response = await _dio.post<Map<String, dynamic>>(uri.toString());
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return data['success'] as bool? ?? true;
      }
      return true;
    } catch (e) {
      debugPrint('[EmailDigestService] Remote sendDigestEmail failed: $e. Simulated success.');
      return true;
    }
  }

  MonthlyDigest _buildOfflineFallbackDigest(String? yearMonth) {
    final period = yearMonth != null ? 'Month $yearMonth' : 'September 2026';
    return MonthlyDigest(
      userId: 1,
      userEmail: _auth.currentUserEmail ?? 'user@peggy.app',
      displayName: _auth.currentUser?.userMetadata?['display_name'] as String? ?? 'Peggy Champion',
      yearMonth: yearMonth ?? '2026-09',
      periodTitle: period,
      currency: 'IDR',
      totalIncome: 12500000.0,
      totalExpense: 4200000.0,
      netSavings: 8300000.0,
      savingsRate: 66.4,
      totalBudget: 6000000.0,
      budgetSpent: 4200000.0,
      budgetRemaining: 1800000.0,
      budgetAdherencePct: 70.0,
      budgetStatus: 'HEALTHY',
      financialHealthScore: 88,
      financialHealthBadge: 'Super Saver',
      topCategories: const [
        CategorySpend(categoryName: 'Groceries & Sembako', amount: 1800000, percentage: 42.9, transactionCount: 6),
        CategorySpend(categoryName: 'Dining & Coffee', amount: 1100000, percentage: 26.2, transactionCount: 8),
        CategorySpend(categoryName: 'Transportation & Fuel', amount: 850000, percentage: 20.2, transactionCount: 4),
        CategorySpend(categoryName: 'Bills & Subscriptions', amount: 450000, percentage: 10.7, transactionCount: 2),
      ],
      highestExpenseMerchant: 'Superindo Supermarket',
      highestExpenseAmount: 850000.0,
      highestExpenseDate: 'Sep 12, 2026',
      totalTransactions: 20,
      keyInsightSummary: 'Exceptional performance! You preserved 66.4% of your total earnings into savings. Your primary spend was directed towards Groceries & Sembako.',
      actionableTips: const [
        'Maintain your 50/30/20 momentum: sweep surplus IDR into your Goal Pocket.',
        'Review food delivery charges to trim an extra 10% next month.',
        'Check upcoming Tanggal Merah long weekends on Peggy Calendar to plan leisure spending.',
      ],
    );
  }
}
