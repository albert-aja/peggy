enum LearningDlcStatus {
  notDownloaded,
  downloading,
  paused,
  verifying,
  installed,
}

class LearningDlcInfo {
  final String id;
  final String title;
  final String subtitle;
  final String description;
  final String version;
  final int totalSizeBytes;
  final List<String> featureHighlights;
  final List<String> assetPacks;

  const LearningDlcInfo({
    this.id = 'dlc_economy_learning_system',
    this.title = 'Economy Learning System',
    this.subtitle = 'Encyclopedia • Historical Events • Guided Lessons',
    this.description =
        'Master personal finance, economics, and global market history. Explore a structured Economic Encyclopedia, immerse yourself in historical financial crises, and conquer interactive Duolingo-style courses with step-by-step quizzes.',
    this.version = '2.1.0',
    this.totalSizeBytes = 16800000, // ~16.8 MB
    this.featureHighlights = const [
      'Comprehensive Economic Encyclopedia with structured concept sections',
      'Historical Economic Events library detailing major global crises & bubbles',
      'Duolingo-style progressive learning paths with interactive checkpoints',
      'Step-by-step exercise player: Multiple choice, True/False & Fill-in-the-blank',
      'Interconnected cross-references linking concepts, events, and lessons',
      'Zero storage bloat: offload anytime while preserving your XP & progress',
    ],
    this.assetPacks = const [
      'Economic Concept Knowledge Base & Glossary (6.2 MB)',
      'Historical Event Timelines & Impact Archives (4.5 MB)',
      'Interactive Exercise Bank & Question Explanations (3.8 MB)',
      'Gamification Badges & Progression Assets (2.3 MB)',
    ],
  });

  String get formattedSize {
    final mb = totalSizeBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }
}
