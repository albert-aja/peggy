import 'package:flutter/material.dart';
import 'package:peggy/core/feature_registry/feature_module.dart';
import 'package:peggy/presentation/screens/economy_news_screen.dart';

class FinancialNewsModule extends FeatureModule {
  @override
  FeatureMetadata get metadata => const FeatureMetadata(
        id: 'financial_news',
        name: 'Financial News & Macro Pulse',
        description:
            'Curated macroeconomic insights, central bank interest rate decisions, inflation indices, and market sentiment digests.',
        icon: Icons.newspaper_rounded,
        version: '1.0.0',
        isCore: false,
        estimatedSizeMb: 1.2,
        requiresNetwork: true,
        category: 'INTELLIGENCE',
      );

  @override
  Map<String, WidgetBuilder> get routes => {
        '/news': (context) => const EconomyNewsScreen(),
      };
}
