import 'package:flutter/material.dart';
import 'package:peggy/core/feature_registry/feature_module.dart';
import 'package:peggy/presentation/screens/education_path_screen.dart';
import 'package:peggy/presentation/screens/education/economy_learning_hub_screen.dart';
import 'package:peggy/presentation/screens/education/learning_dlc_screen.dart';

class FinancialLearningModule extends FeatureModule {
  @override
  FeatureMetadata get metadata => const FeatureMetadata(
        id: 'financial_learning',
        name: 'Financial Learning & Encyclopedia',
        description:
            'Interactive economic learning journeys, practical personal finance quizzes, and encyclopedic term definitions.',
        icon: Icons.school_rounded,
        version: '1.0.0',
        isCore: false,
        estimatedSizeMb: 8.0,
        requiresNetwork: false,
        category: 'EDUCATION',
      );

  @override
  Map<String, WidgetBuilder> get routes => {
        '/education': (context) => const EducationPathScreen(),
        '/learning-hub': (context) => EconomyLearningHubScreen(
              onOpenDlcManager: () => Navigator.pushNamed(context, '/learning-dlc'),
            ),
        '/learning-dlc': (context) => LearningDlcScreen(
              onLaunchLearning: () => Navigator.pushReplacementNamed(context, '/education'),
            ),
      };
}
