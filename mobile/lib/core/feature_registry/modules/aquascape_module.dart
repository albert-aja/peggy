import 'package:flutter/material.dart';
import 'package:peggy/core/feature_registry/feature_module.dart';
import 'package:peggy/presentation/screens/aquascape_screen.dart';
import 'package:peggy/presentation/screens/aquascape/aquascape_dlc_screen.dart';

class AquascapeModule extends FeatureModule {
  @override
  FeatureMetadata get metadata => const FeatureMetadata(
        id: 'aquascape',
        name: 'Virtual Aquascape Simulation',
        description:
            'Interactive aquatic ecosystem simulator powered by Flame engine, featuring fish progression and tank customization.',
        icon: Icons.water_rounded,
        version: '1.0.0',
        isCore: false,
        estimatedSizeMb: 18.5,
        requiresNetwork: false,
        category: 'GAMIFICATION',
      );

  @override
  Map<String, WidgetBuilder> get routes => {
        '/aquascape': (context) => const AquascapeScreen(),
        '/aquascape-dlc': (context) => AquascapeDlcScreen(
              onLaunchAquascape: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const AquascapeScreen()),
              ),
            ),
      };
}
