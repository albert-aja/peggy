import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'auth_service.dart';
import '../../presentation/widgets/step_up_auth_modal.dart';

/// Represents an individual step-up authentication audit trail entry
class StepUpAuthRecord {
  final String id;
  final DateTime timestamp;
  final double amount;
  final String actionDescription;
  final String method; // 'BIOMETRIC' or 'PIN_FALLBACK'
  final bool isSuccess;
  final String? failureReason;

  const StepUpAuthRecord({
    required this.id,
    required this.timestamp,
    required this.amount,
    required this.actionDescription,
    required this.method,
    required this.isSuccess,
    this.failureReason,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'timestamp': timestamp.toIso8601String(),
    'amount': amount,
    'actionDescription': actionDescription,
    'method': method,
    'isSuccess': isSuccess,
    'failureReason': failureReason,
  };

  factory StepUpAuthRecord.fromJson(Map<String, dynamic> json) {
    return StepUpAuthRecord(
      id: json['id'] as String? ?? const Uuid().v4(),
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'] as String) ?? DateTime.now()
          : DateTime.now(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      actionDescription: json['actionDescription'] as String? ?? 'High-Value Transaction',
      method: json['method'] as String? ?? 'BIOMETRIC',
      isSuccess: json['isSuccess'] as bool? ?? false,
      failureReason: json['failureReason'] as String?,
    );
  }
}

/// Service managing Biometric Step-Up Authentication for High-Value Transactions.
///
/// Prompts secondary biometric (Face ID / Fingerprint) or PIN confirmation
/// whenever a transaction or fund transfer exceeds a configurable threshold.
class StepUpAuthService {
  static final StepUpAuthService _instance = StepUpAuthService._internal();
  factory StepUpAuthService() => _instance;
  StepUpAuthService._internal();

  static const String keyStepUpEnabled = 'step_up_auth_enabled';
  static const String keyThresholdAmount = 'step_up_threshold_amount';
  static const String keyAllowPinFallback = 'step_up_allow_pin_fallback';
  static const String keyAuditRecords = 'step_up_audit_records';

  /// Standard threshold presets in Indonesian Rupiah (IDR)
  static const List<double> defaultThresholdPresets = [
    1000000.0,  // Rp 1.000.000
    2500000.0,  // Rp 2.500.000
    5000000.0,  // Rp 5.000.000 (Default)
    10000000.0, // Rp 10.000.000
    25000000.0, // Rp 25.000.000
    50000000.0, // Rp 50.000.000
  ];

  bool _isStepUpEnabled = true;
  double _thresholdAmount = 5000000.0; // Default Rp 5.000.000
  bool _allowPinFallback = true;
  final List<StepUpAuthRecord> _auditRecords = [];

  bool get isStepUpEnabled => _isStepUpEnabled;
  double get thresholdAmount => _thresholdAmount;
  bool get allowPinFallback => _allowPinFallback;
  List<StepUpAuthRecord> get auditRecords => List.unmodifiable(_auditRecords);

  /// Load persisted step-up preferences & audit history
  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isStepUpEnabled = prefs.getBool(keyStepUpEnabled) ?? true;
      _thresholdAmount = prefs.getDouble(keyThresholdAmount) ?? 5000000.0;
      _allowPinFallback = prefs.getBool(keyAllowPinFallback) ?? true;

      final recordsJson = prefs.getStringList(keyAuditRecords);
      if (recordsJson != null) {
        _auditRecords.clear();
        for (final item in recordsJson) {
          try {
            final decoded = jsonDecode(item) as Map<String, dynamic>;
            _auditRecords.add(StepUpAuthRecord.fromJson(decoded));
          } catch (_) {}
        }
      }
    } catch (_) {
      // Use in-memory defaults if storage is unavailable
    }
  }

  /// Evaluates whether a transaction amount triggers step-up verification
  bool isStepUpRequiredForAmount(double amount) {
    if (!_isStepUpEnabled) return false;
    return amount >= _thresholdAmount;
  }

  /// Formats amount into clean Indonesian Rupiah string
  static String formatAmount(double amount) {
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return formatter.format(amount);
  }

  /// Update enabled state
  Future<void> setStepUpEnabled(bool enabled) async {
    _isStepUpEnabled = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(keyStepUpEnabled, enabled);
    } catch (_) {}
  }

  /// Update threshold amount
  Future<void> setThresholdAmount(double amount) async {
    _thresholdAmount = amount;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(keyThresholdAmount, amount);
    } catch (_) {}
  }

  /// Update PIN fallback option
  Future<void> setAllowPinFallback(bool allow) async {
    _allowPinFallback = allow;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(keyAllowPinFallback, allow);
    } catch (_) {}
  }

  /// Append an audit event to the security trail
  Future<void> recordAudit(StepUpAuthRecord record) async {
    _auditRecords.insert(0, record);
    // Keep last 50 entries
    if (_auditRecords.length > 50) {
      _auditRecords.removeRange(50, _auditRecords.length);
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = _auditRecords.map((r) => jsonEncode(r.toJson())).toList();
      await prefs.setStringList(keyAuditRecords, encoded);
    } catch (_) {}
  }

  /// Clear audit history
  Future<void> clearAuditLogs() async {
    _auditRecords.clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(keyAuditRecords);
    } catch (_) {}
  }

  /// Prompt step-up authentication sheet or direct biometric challenge.
  /// Returns `true` if authorized, `false` otherwise.
  Future<bool> promptStepUpAuthentication({
    required BuildContext context,
    required double amount,
    required String actionDescription,
    String? pocketName,
  }) async {
    if (!isStepUpRequiredForAmount(amount)) {
      return true;
    }

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: false,
      enableDrag: false,
      builder: (ctx) => StepUpAuthModal(
        amount: amount,
        actionDescription: actionDescription,
        pocketName: pocketName,
        thresholdAmount: _thresholdAmount,
        allowPinFallback: _allowPinFallback,
      ),
    );

    final isAuthorized = result ?? false;

    // Log the event in audit history
    await recordAudit(
      StepUpAuthRecord(
        id: const Uuid().v4(),
        timestamp: DateTime.now(),
        amount: amount,
        actionDescription: actionDescription,
        method: 'STEP_UP_CHALLENGE',
        isSuccess: isAuthorized,
        failureReason: isAuthorized ? null : 'User cancelled or failed authentication challenge',
      ),
    );

    return isAuthorized;
  }
}
