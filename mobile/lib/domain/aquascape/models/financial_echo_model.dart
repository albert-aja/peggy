import 'package:flutter/material.dart';

enum FlowVisualState {
  sustainable, // smooth calm currents
  activeFlow,  // energetic movement
  disturbed,   // subtly disturbed current
  neutral,     // calm ambient
}

enum StructureVisualState {
  vibrant,   // rich healthy coral colors
  growing,   // gradual regrowth
  subdued,   // subdued vibrancy
  neutral,   // standard balanced reef
}

enum PatternVisualState {
  serene,    // gentle drifting, smooth bioluminescence
  shifting,  // brief light ripples
  unsettled, // more visible unsettled movement
  neutral,   // normal baseline
}

enum ResilienceVisualState {
  luminous,  // steady deep illumination
  steady,    // moderate calm light
  subdued,   // gentle subdued illumination
  neutral,   // peaceful baseline
}

class FinancialEchoState {
  final FlowVisualState flowState;
  final StructureVisualState structureState;
  final PatternVisualState patternState;
  final ResilienceVisualState resilienceState;

  // Numerical indicators (0.0 to 1.0, smoothed)
  final double flowScore;
  final double structureScore;
  final double patternScore;
  final double resilienceScore;

  // Explanatory messages for the user
  final String flowExplanation;
  final String structureExplanation;
  final String patternExplanation;
  final String resilienceExplanation;

  // Overall ecosystem feeling
  final String ecosystemHeadline;
  final String ecosystemSummary;

  const FinancialEchoState({
    required this.flowState,
    required this.structureState,
    required this.patternState,
    required this.resilienceState,
    required this.flowScore,
    required this.structureScore,
    required this.patternScore,
    required this.resilienceScore,
    required this.flowExplanation,
    required this.structureExplanation,
    required this.patternExplanation,
    required this.resilienceExplanation,
    required this.ecosystemHeadline,
    required this.ecosystemSummary,
  });

  /// Default peaceful state for new users or inactive periods
  factory FinancialEchoState.neutral() {
    return const FinancialEchoState(
      flowState: FlowVisualState.neutral,
      structureState: StructureVisualState.neutral,
      patternState: PatternVisualState.neutral,
      resilienceState: ResilienceVisualState.neutral,
      flowScore: 0.75,
      structureScore: 0.75,
      patternScore: 0.80,
      resilienceScore: 0.70,
      flowExplanation:
          'Your surface water currents are calm and balanced. Peggy observes spending trends relative to your income over time.',
      structureExplanation:
          'Your reef is resting peacefully. Coral stability reflects consistent balance organization across your pockets.',
      patternExplanation:
          'Twilight organisms drift steadily. This layer observes consistency compared to your personal spending baseline.',
      resilienceExplanation:
          'Deep waters glow gently. Deep-sea luminosity reflects your safety reserves and emergency breathing room.',
      ecosystemHeadline: 'Sanctuary in Peaceful Harmony',
      ecosystemSummary:
          'The ocean is resting in equilibrium. As you record transactions and budget goals, the ecosystem responds gently.',
    );
  }

  Color get flowBadgeColor {
    switch (flowState) {
      case FlowVisualState.sustainable:
        return Colors.tealAccent;
      case FlowVisualState.activeFlow:
        return Colors.lightBlueAccent;
      case FlowVisualState.disturbed:
        return Colors.orangeAccent;
      case FlowVisualState.neutral:
        return Colors.cyanAccent;
    }
  }

  Color get structureBadgeColor {
    switch (structureState) {
      case StructureVisualState.vibrant:
      case StructureVisualState.growing:
        return Colors.greenAccent;
      case StructureVisualState.subdued:
        return Colors.amberAccent;
      case StructureVisualState.neutral:
        return Colors.tealAccent;
    }
  }

  Color get resilienceBadgeColor {
    switch (resilienceState) {
      case ResilienceVisualState.luminous:
        return Colors.purpleAccent;
      case ResilienceVisualState.steady:
      case ResilienceVisualState.neutral:
        return Colors.cyanAccent;
      case ResilienceVisualState.subdued:
        return Colors.blueGrey;
    }
  }
}
