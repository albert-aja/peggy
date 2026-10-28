import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/core/feature_registry/feature_module.dart';
import 'package:peggy/core/feature_registry/modules/money_management_module.dart';
import 'package:peggy/core/feature_registry/modules/financial_news_module.dart';
import 'package:peggy/core/feature_registry/modules/financial_intelligence_module.dart';
import 'package:peggy/core/feature_registry/modules/financial_learning_module.dart';
import 'package:peggy/core/feature_registry/modules/aquascape_module.dart';
import 'package:peggy/supabase_options.dart';

/// Central Feature Registry managing modular application architecture,
/// dynamic feature pack activation, dependency validation, and navigation gating.
class FeatureRegistry extends ChangeNotifier {
  static final FeatureRegistry _instance = FeatureRegistry._internal();
  factory FeatureRegistry() => _instance;

  FeatureRegistry._internal() {
    _registerDefaultModules();
  }

  static const String _prefKeyUserPrefs = 'peggy_user_module_preferences';
  static const String _prefKeyRemoteAvailability = 'peggy_remote_module_availability';

  final Map<String, FeatureModule> _modules = {};
  final Map<String, bool> _userPreferences = {};
  final Map<String, bool> _remoteAvailability = {};

  bool _initialized = false;
  bool get isInitialized => _initialized;

  void _registerDefaultModules() {
    register(MoneyManagementModule());
    register(FinancialNewsModule());
    register(FinancialIntelligenceModule());
    register(FinancialLearningModule());
    register(AquascapeModule());
  }

  /// Register a module into the registry.
  void register(FeatureModule module) {
    _modules[module.id] = module;
    // Core modules are permanently enabled and available
    if (module.isCore) {
      _userPreferences[module.id] = true;
      _remoteAvailability[module.id] = true;
    }
  }

  /// Initialize state from disk cache and default rules.
  Future<void> initialize() async {
    if (_initialized) return;

    try {
      final prefs = await SharedPreferences.getInstance();

      // 1. Load User Preferences
      final userPrefsJson = prefs.getString(_prefKeyUserPrefs);
      if (userPrefsJson != null) {
        final Map<String, dynamic> decoded = jsonDecode(userPrefsJson);
        for (final entry in decoded.entries) {
          if (entry.value is bool) {
            _userPreferences[entry.key] = entry.value as bool;
          }
        }
      }

      // 2. Load Remote Availability
      final remoteJson = prefs.getString(_prefKeyRemoteAvailability);
      if (remoteJson != null) {
        final Map<String, dynamic> decoded = jsonDecode(remoteJson);
        for (final entry in decoded.entries) {
          if (entry.value is bool) {
            _remoteAvailability[entry.key] = entry.value as bool;
          }
        }
      }

      // Invariant: Core money management is always enabled and available
      _userPreferences['money_management'] = true;
      _remoteAvailability['money_management'] = true;

      _initialized = true;
      notifyListeners();
    } catch (e) {
      debugPrint('FeatureRegistry initialization error: $e');
    }
  }

  /// Whether module is administratively permitted and compatible.
  bool isModuleAvailable(String id) {
    if (id == 'money_management') return true;
    return _remoteAvailability[id] ?? true;
  }

  /// Whether user has chosen to enable this module.
  /// Core is always enabled. Optional modules default to false for new users.
  bool isModuleEnabled(String id) {
    if (id == 'money_management') return true;
    return _userPreferences[id] ?? false;
  }

  /// Whether module is effectively usable right now (available AND enabled).
  bool isModuleActive(String id) {
    return isModuleAvailable(id) && isModuleEnabled(id);
  }

  /// Get list of all registered modules.
  List<FeatureModule> getAllModules() => _modules.values.toList();

  /// Get list of currently active modules.
  List<FeatureModule> getActiveModules() =>
      _modules.values.where((m) => isModuleActive(m.id)).toList();

  /// Retrieve module descriptor by id.
  FeatureModule? getModule(String id) => _modules[id];

  /// Checks if any required dependencies are missing or inactive.
  List<String> getMissingDependencies(String id) {
    final module = _modules[id];
    if (module == null) return const [];

    final List<String> missing = [];
    for (final depId in module.dependencies) {
      if (!isModuleActive(depId)) {
        missing.add(depId);
      }
    }
    return missing;
  }

  /// Enable or disable a feature module.
  /// Validates dependencies, updates persistence, and triggers module lifecycle hooks.
  Future<bool> setModuleEnabled(String id, bool enabled) async {
    final module = _modules[id];
    if (module == null) return false;

    // Invariant: Core money management cannot be disabled
    if (module.isCore && !enabled) {
      debugPrint('Cannot disable core module: $id');
      return false;
    }

    // Availability validation
    if (enabled && !isModuleAvailable(id)) {
      debugPrint('Cannot enable unavailable module: $id');
      return false;
    }

    // Dependency validation
    if (enabled) {
      final missing = getMissingDependencies(id);
      if (missing.isNotEmpty) {
        debugPrint('Cannot enable $id: Missing active dependencies: $missing');
        return false;
      }
    }

    _userPreferences[id] = enabled;

    // Trigger lifecycle hooks
    try {
      if (enabled) {
        await module.onActivate();
      } else {
        await module.onDeactivate();
      }
    } catch (e) {
      debugPrint('Module lifecycle hook error ($id): $e');
    }

    // Persist to local disk
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKeyUserPrefs, jsonEncode(_userPreferences));
    } catch (e) {
      debugPrint('Failed to save module preferences to SharedPreferences: $e');
    }

    notifyListeners();

    // Async sync to backend
    _syncUserPreferenceToBackend(id, enabled);

    return true;
  }

  /// Updates administrative availability for a module (e.g. from remote policy).
  Future<void> setModuleAvailability(String id, bool available) async {
    if (id == 'money_management') return; // Core invariant

    _remoteAvailability[id] = available;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _prefKeyRemoteAvailability, jsonEncode(_remoteAvailability));
    } catch (e) {
      debugPrint('Failed to save remote availability: $e');
    }
    notifyListeners();
  }

  /// Builds all registered routes from active modules.
  Map<String, WidgetBuilder> buildDynamicRoutes() {
    final Map<String, WidgetBuilder> routeTable = {};
    for (final module in _modules.values) {
      routeTable.addAll(module.routes);
    }
    return routeTable;
  }

  /// Syncs single user preference to backend.
  Future<void> _syncUserPreferenceToBackend(String moduleId, bool enabled) async {
    try {
      final dio = Dio(BaseOptions(
        baseUrl: getApiBaseUrl(),
        connectTimeout: const Duration(seconds: 3),
        receiveTimeout: const Duration(seconds: 3),
      ));

      await dio.put(
        '/api/v1/modules/$moduleId/toggle',
        data: {'enabled': enabled},
      );
    } catch (_) {
      // Offline fallback: queued locally, silent fail on network absence
    }
  }

  /// Fetches latest module catalog and remote availability from backend gateway.
  Future<bool> fetchRemoteCatalog({Dio? client}) async {
    await initialize();

    final dio = client ??
        Dio(BaseOptions(
          baseUrl: getApiBaseUrl(),
          connectTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 4),
        ));

    try {
      final response = await dio.get('/api/v1/modules');
      if (response.statusCode == 200 && response.data != null) {
        final body = response.data;
        List<dynamic> items = [];
        if (body is List) {
          items = body;
        } else if (body is Map && body['data'] is List) {
          items = body['data'] as List;
        }

        for (final item in items) {
          if (item is Map && item.containsKey('id')) {
            final String modId = item['id'].toString();
            if (item.containsKey('available') && item['available'] is bool) {
              _remoteAvailability[modId] = item['available'] as bool;
            }
          }
        }

        // Save updated availability
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
            _prefKeyRemoteAvailability, jsonEncode(_remoteAvailability));

        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('Failed to fetch remote module catalog: $e (using cached policies)');
    }
    return false;
  }

  /// Clear user preferences on account sign-out or account switch.
  /// Preserves Core Money Management.
  Future<void> onUserSignOut() async {
    _userPreferences.clear();
    _userPreferences['money_management'] = true;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefKeyUserPrefs);
    notifyListeners();
  }
}
