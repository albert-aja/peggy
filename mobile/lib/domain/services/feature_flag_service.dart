import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/models/feature_flag_config.dart';
import 'package:peggy/supabase_options.dart';

/// Client-side remote configuration and feature flag resolution engine.
/// Evaluates server-pushed feature gating, maintains offline cache in SharedPreferences,
/// and provides local overrides for testing and developer debugging.
class FeatureFlagService {
  static final FeatureFlagService _instance = FeatureFlagService._internal();

  factory FeatureFlagService() => _instance;

  FeatureFlagService._internal();

  static const String _prefKeyCachedFlags = 'peggy_feature_flags_cache';
  static const String _prefKeyOverrides = 'peggy_feature_flags_overrides';

  final Map<String, bool> _activeFlags = {
    FeatureFlagKeys.ocrReceiptParsing: true,
    FeatureFlagKeys.geminiCopilot: true,
    FeatureFlagKeys.liveCryptoTickers: true,
    FeatureFlagKeys.smartAffordabilitySim: true,
    FeatureFlagKeys.qrisDynamicDebtMin: true,
  };

  final Map<String, Map<String, dynamic>> _activeConfigs = {};
  final Map<String, bool> _localOverrides = {};

  final ValueNotifier<Map<String, bool>> flagsNotifier =
      ValueNotifier<Map<String, bool>>({});

  bool _initialized = false;

  /// Initialize local cached flags and overrides from disk.
  Future<void> initialize() async {
    if (_initialized) return;

    try {
      final prefs = await SharedPreferences.getInstance();

      // 1. Load cached server flags
      final cachedJson = prefs.getString(_prefKeyCachedFlags);
      if (cachedJson != null) {
        final Map<String, dynamic> decoded = jsonDecode(cachedJson);
        for (final entry in decoded.entries) {
          if (entry.value is bool) {
            _activeFlags[entry.key] = entry.value as bool;
          }
        }
      }

      // 2. Load developer / test overrides
      final overridesJson = prefs.getString(_prefKeyOverrides);
      if (overridesJson != null) {
        final Map<String, dynamic> decoded = jsonDecode(overridesJson);
        for (final entry in decoded.entries) {
          if (entry.value is bool) {
            _localOverrides[entry.key] = entry.value as bool;
          }
        }
      }

      _notifyChange();
      _initialized = true;
    } catch (e) {
      debugPrint('FeatureFlagService init error: $e');
    }
  }

  /// Whether a specific feature is enabled (taking into account local developer overrides).
  bool isFeatureEnabled(String flagKey, {bool defaultValue = true}) {
    // 1. Highest precedence: Local override
    if (_localOverrides.containsKey(flagKey)) {
      return _localOverrides[flagKey]!;
    }

    // 2. Active server flag
    if (_activeFlags.containsKey(flagKey)) {
      return _activeFlags[flagKey]!;
    }

    return defaultValue;
  }

  /// Get remote config payload for a feature flag.
  Map<String, dynamic> getConfigPayload(String flagKey) {
    return _activeConfigs[flagKey] ?? const {};
  }

  /// Get a typed parameter from remote config payload.
  T getParam<T>(String flagKey, String paramKey, T defaultValue) {
    final payload = getConfigPayload(flagKey);
    if (payload.containsKey(paramKey) && payload[paramKey] is T) {
      return payload[paramKey] as T;
    }
    return defaultValue;
  }

  /// Fetches remote configuration from Peggy API Gateway.
  Future<bool> fetchRemoteConfig({
    String? userId,
    String clientPlatform = 'ANDROID',
    String appVersion = '1.0.0',
    bool isPro = false,
    Dio? client,
  }) async {
    await initialize();

    final dio = client ??
        Dio(
          BaseOptions(
            baseUrl: getApiBaseUrl(),
            connectTimeout: const Duration(seconds: 4),
            receiveTimeout: const Duration(seconds: 4),
          ),
        );

    try {
      final response = await dio.get(
        '/api/v1/feature-flags/active',
        queryParameters: {
          if (userId != null && userId.isNotEmpty) 'userId': userId,
          'platform': clientPlatform,
          'version': appVersion,
          'isPro': isPro,
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        final body = response.data;
        Map<String, dynamic> data = {};
        if (body is Map<String, dynamic>) {
          data = body.containsKey('data') && body['data'] is Map<String, dynamic>
              ? body['data'] as Map<String, dynamic>
              : body;
        }

        if (data.containsKey('flags') && data['flags'] is Map<String, dynamic>) {
          final flagsMap = data['flags'] as Map<String, dynamic>;
          for (final entry in flagsMap.entries) {
            if (entry.value is bool) {
              _activeFlags[entry.key] = entry.value as bool;
            }
          }
        }

        if (data.containsKey('configs') && data['configs'] is Map<String, dynamic>) {
          final configsMap = data['configs'] as Map<String, dynamic>;
          for (final entry in configsMap.entries) {
            if (entry.value is Map<String, dynamic>) {
              _activeConfigs[entry.key] = entry.value as Map<String, dynamic>;
            }
          }
        }

        // Persist to SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefKeyCachedFlags, jsonEncode(_activeFlags));

        _notifyChange();
        return true;
      }
    } catch (e) {
      debugPrint('Failed to fetch remote config: $e (Using cached/default values)');
    }

    return false;
  }

  /// Sets a local override (e.g. for developer debug testing in Settings).
  Future<void> setLocalOverride(String flagKey, bool? enabled) async {
    await initialize();
    if (enabled == null) {
      _localOverrides.remove(flagKey);
    } else {
      _localOverrides[flagKey] = enabled;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKeyOverrides, jsonEncode(_localOverrides));

    _notifyChange();
  }

  /// Clear all local developer overrides.
  Future<void> clearAllOverrides() async {
    _localOverrides.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefKeyOverrides);
    _notifyChange();
  }

  /// Returns map of all current flags merged with local overrides.
  Map<String, bool> getAllResolvedFlags() {
    final Map<String, bool> resolved = Map.from(_activeFlags);
    for (final entry in _localOverrides.entries) {
      resolved[entry.key] = entry.value;
    }
    return resolved;
  }

  /// Check whether a flag has an active local override.
  bool hasLocalOverride(String flagKey) {
    return _localOverrides.containsKey(flagKey);
  }

  void _notifyChange() {
    flagsNotifier.value = getAllResolvedFlags();
  }
}
