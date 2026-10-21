enum DlcDownloadStatus {
  notDownloaded,
  downloading,
  paused,
  verifying,
  installed,
  error,
}

class AquascapeDlcInfo {
  final String id;
  final String title;
  final String subtitle;
  final String description;
  final String version;
  final int totalSizeBytes; // e.g. 28.4 MB
  final List<String> featureHighlights;
  final List<String> assetPacks;

  const AquascapeDlcInfo({
    this.id = 'dlc_aquascape_living_ocean',
    this.title = 'Aquascape: Living Ocean',
    this.subtitle = 'Interactive Financial Ecosystem & Collectibles',
    this.description =
        'Immerse yourself in a living, tranquil marine sanctuary that gently mirrors your financial journey. Collect over 50 colorful aquatic creatures and lush flora across 4 continuous ocean depths with real-time day and night cycles.',
    this.version = '1.2.0',
    this.totalSizeBytes = 28450000, // ~28.45 MB
    this.featureHighlights = const [
      'Continuous 4-layer ocean from surface shimmer to the dark abyss',
      'Non-judgmental environmental reflection of your financial flow & habits',
      'Real-time synchronized Day, Sunset, and Night ambient lighting',
      'Collect, feed, and interact with 50+ species across 4 rarity tiers',
      'Smooth pan & pinch-to-zoom interactive Flame game engine',
      'Zero storage bloat: offload or reinstall anytime without losing progress',
    ],
    this.assetPacks = const [
      'Marine Creature AI & Vector Rigging Pack (12.4 MB)',
      'Coral Reef Formations & Deep Abyss Terrain (8.1 MB)',
      'Day/Night Ambient Shaders & Water Caustics (4.6 MB)',
      'Marine Soundscapes & Acoustic Particles (3.3 MB)',
    ],
  });

  String get formattedSize {
    final mb = totalSizeBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }
}
