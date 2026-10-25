/// Core constants for Peggy Remote Feature Flags.
class FeatureFlagKeys {
  /// Instant OCR receipt parsing and line-item extraction
  static const String ocrReceiptParsing = 'ocr_receipt_parsing';

  /// Gemini 2.0 conversational financial copilot & budget diagnostics
  static const String geminiCopilot = 'gemini_copilot';

  /// Streaming crypto rates (BTC, ETH, SOL) and daily commodity price tickers
  static const String liveCryptoTickers = 'live_crypto_tickers';

  /// Safe-to-spend forward-looking affordability simulator
  static const String smartAffordabilitySim = 'smart_affordability_sim';

  /// Dynamic QRIS 2.0 bill-splitting graph debt minimizer
  static const String qrisDynamicDebtMin = 'qris_dynamic_debt_min';
}

/// Metadata and remote configuration payload for a single feature flag.
class FeatureFlagConfig {
  final String key;
  final String name;
  final bool enabled;
  final int rolloutPercentage;
  final String minAppVersion;
  final Map<String, dynamic> payload;

  const FeatureFlagConfig({
    required this.key,
    required this.name,
    required this.enabled,
    this.rolloutPercentage = 100,
    this.minAppVersion = '1.0.0',
    this.payload = const {},
  });

  factory FeatureFlagConfig.fromJson(Map<String, dynamic> json) {
    return FeatureFlagConfig(
      key: json['key'] as String? ?? '',
      name: json['name'] as String? ?? '',
      enabled: json['enabled'] as bool? ?? false,
      rolloutPercentage: json['rolloutPercentage'] as int? ?? 100,
      minAppVersion: json['minAppVersion'] as String? ?? '1.0.0',
      payload: json['payload'] is Map<String, dynamic>
          ? json['payload'] as Map<String, dynamic>
          : const {},
    );
  }

  Map<String, dynamic> toJson() => {
        'key': key,
        'name': name,
        'enabled': enabled,
        'rolloutPercentage': rolloutPercentage,
        'minAppVersion': minAppVersion,
        'payload': payload,
      };
}
