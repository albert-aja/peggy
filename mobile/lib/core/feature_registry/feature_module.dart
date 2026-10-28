import 'package:flutter/material.dart';

/// Metadata describing a feature module within Peggy's layered architecture.
class FeatureMetadata {
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final String version;
  final bool isCore;
  final List<String> dependencies;
  final double estimatedSizeMb;
  final bool requiresNetwork;
  final String category;

  const FeatureMetadata({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    this.version = '1.0.0',
    this.isCore = false,
    this.dependencies = const [],
    this.estimatedSizeMb = 0.0,
    this.requiresNetwork = false,
    this.category = 'FINANCE',
  });
}

/// Abstract contract that each modular feature pack must implement.
abstract class FeatureModule {
  FeatureMetadata get metadata;

  String get id => metadata.id;
  String get name => metadata.name;
  bool get isCore => metadata.isCore;
  List<String> get dependencies => metadata.dependencies;

  /// Route mappings registered by this module.
  Map<String, WidgetBuilder> get routes => const {};

  /// Hook invoked when this module is activated by the user.
  Future<void> onActivate() async {}

  /// Hook invoked when this module is deactivated by the user.
  /// Disabling must not delete data or user progress.
  Future<void> onDeactivate() async {}
}
