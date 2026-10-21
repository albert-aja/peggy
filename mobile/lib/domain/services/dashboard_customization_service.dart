import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/models/dashboard_widget_item.dart';

/// Domain service managing dashboard widget ordering, visibility toggling,
/// and local persistence.
class DashboardCustomizationService {
  static final DashboardCustomizationService _instance = DashboardCustomizationService._internal();
  factory DashboardCustomizationService() => _instance;

  DashboardCustomizationService._internal();

  static const String _prefKey = 'dashboard_widgets_order_v1';

  final ValueNotifier<List<DashboardWidgetItem>> widgetConfigNotifier =
      ValueNotifier<List<DashboardWidgetItem>>(DashboardWidgetItem.defaultWidgets);

  bool _isLoaded = false;

  /// Load persisted configuration or initialize with default layout.
  Future<List<DashboardWidgetItem>> loadConfiguration() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedJsonList = prefs.getStringList(_prefKey);

      if (savedJsonList == null || savedJsonList.isEmpty) {
        widgetConfigNotifier.value = List.of(DashboardWidgetItem.defaultWidgets);
        _isLoaded = true;
        return widgetConfigNotifier.value;
      }

      final List<DashboardWidgetItem> loaded = [];
      for (final jsonStr in savedJsonList) {
        try {
          final map = jsonDecode(jsonStr) as Map<String, dynamic>;
          loaded.add(DashboardWidgetItem.fromJson(map));
        } catch (_) {}
      }

      // Check if any newly added default widgets are missing from saved state
      final existingIds = loaded.map((w) => w.id).toSet();
      for (final defaultWidget in DashboardWidgetItem.defaultWidgets) {
        if (!existingIds.contains(defaultWidget.id)) {
          loaded.add(defaultWidget);
        }
      }

      widgetConfigNotifier.value = loaded;
      _isLoaded = true;
      return loaded;
    } catch (_) {
      widgetConfigNotifier.value = List.of(DashboardWidgetItem.defaultWidgets);
      _isLoaded = true;
      return widgetConfigNotifier.value;
    }
  }

  /// Get current widget configuration synchronously (loads defaults if not yet initialized).
  List<DashboardWidgetItem> get currentWidgets {
    if (!_isLoaded) {
      loadConfiguration();
    }
    return widgetConfigNotifier.value;
  }

  /// Persist the custom ordered and toggled widget list.
  Future<void> saveConfiguration(List<DashboardWidgetItem> widgets) async {
    widgetConfigNotifier.value = List.of(widgets);
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = widgets.map((w) => jsonEncode(w.toJson())).toList();
      await prefs.setStringList(_prefKey, jsonList);
    } catch (_) {}
  }

  /// Reorder widgets within the list and persist.
  Future<void> reorderWidgets(int oldIndex, int newIndex) async {
    final current = List<DashboardWidgetItem>.from(widgetConfigNotifier.value);
    if (newIndex > oldIndex) {
      newIndex -= 1;
    }
    if (oldIndex < 0 || oldIndex >= current.length || newIndex < 0 || newIndex >= current.length) {
      return;
    }
    final item = current.removeAt(oldIndex);
    current.insert(newIndex, item);
    await saveConfiguration(current);
  }

  /// Toggle visibility of a specific widget by ID.
  Future<void> toggleWidgetVisibility(String id, bool isEnabled) async {
    final current = List<DashboardWidgetItem>.from(widgetConfigNotifier.value);
    final index = current.indexWhere((w) => w.id == id);
    if (index != -1) {
      final target = current[index];
      if (target.isLocked) return; // Cannot disable locked widgets
      current[index] = target.copyWith(isEnabled: isEnabled);
      await saveConfiguration(current);
    }
  }

  /// Reset all widget order and visibility to Peggy factory defaults.
  Future<void> resetToDefault() async {
    await saveConfiguration(DashboardWidgetItem.defaultWidgets);
  }
}
