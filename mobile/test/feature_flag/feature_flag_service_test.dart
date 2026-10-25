import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/models/feature_flag_config.dart';
import 'package:peggy/domain/services/feature_flag_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Dynamic Feature Flags & Remote Config Service Tests', () {
    late FeatureFlagService service;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      service = FeatureFlagService();
      await service.clearAllOverrides();
    });

    test('Default baseline flags are enabled', () async {
      expect(service.isFeatureEnabled(FeatureFlagKeys.ocrReceiptParsing), isTrue);
      expect(service.isFeatureEnabled(FeatureFlagKeys.geminiCopilot), isTrue);
      expect(service.isFeatureEnabled(FeatureFlagKeys.liveCryptoTickers), isTrue);
      expect(service.isFeatureEnabled(FeatureFlagKeys.smartAffordabilitySim), isTrue);
      expect(service.isFeatureEnabled(FeatureFlagKeys.qrisDynamicDebtMin), isTrue);
    });

    test('Setting local override takes precedence over default and server values', () async {
      // 1. Initially enabled
      expect(service.isFeatureEnabled(FeatureFlagKeys.ocrReceiptParsing), isTrue);

      // 2. Kill-switch via local override
      await service.setLocalOverride(FeatureFlagKeys.ocrReceiptParsing, false);
      expect(service.isFeatureEnabled(FeatureFlagKeys.ocrReceiptParsing), isFalse);
      expect(service.hasLocalOverride(FeatureFlagKeys.ocrReceiptParsing), isTrue);

      // 3. Re-enable via local override
      await service.setLocalOverride(FeatureFlagKeys.ocrReceiptParsing, true);
      expect(service.isFeatureEnabled(FeatureFlagKeys.ocrReceiptParsing), isTrue);

      // 4. Clear single override
      await service.setLocalOverride(FeatureFlagKeys.ocrReceiptParsing, null);
      expect(service.hasLocalOverride(FeatureFlagKeys.ocrReceiptParsing), isFalse);
    });

    test('Clearing all overrides restores baseline server configs', () async {
      await service.setLocalOverride(FeatureFlagKeys.geminiCopilot, false);
      await service.setLocalOverride(FeatureFlagKeys.liveCryptoTickers, false);

      expect(service.isFeatureEnabled(FeatureFlagKeys.geminiCopilot), isFalse);
      expect(service.isFeatureEnabled(FeatureFlagKeys.liveCryptoTickers), isFalse);

      await service.clearAllOverrides();

      expect(service.isFeatureEnabled(FeatureFlagKeys.geminiCopilot), isTrue);
      expect(service.isFeatureEnabled(FeatureFlagKeys.liveCryptoTickers), isTrue);
    });

    test('Reactive ValueNotifier fires on override change', () async {
      Map<String, bool>? capturedFlags;
      service.flagsNotifier.addListener(() {
        capturedFlags = service.flagsNotifier.value;
      });

      await service.setLocalOverride(FeatureFlagKeys.liveCryptoTickers, false);

      expect(capturedFlags, isNotNull);
      expect(capturedFlags![FeatureFlagKeys.liveCryptoTickers], isFalse);
    });

    test('FeatureFlagConfig JSON serialization and deserialization', () {
      final config = FeatureFlagConfig(
        key: 'ocr_receipt_parsing',
        name: 'OCR Receipt Parsing & Itemizer',
        enabled: true,
        rolloutPercentage: 75,
        minAppVersion: '1.2.0',
        payload: {
          'ocr_engine': 'gemini_vision_and_regex',
          'max_image_mb': 5,
        },
      );

      final json = config.toJson();
      expect(json['key'], equals('ocr_receipt_parsing'));
      expect(json['rolloutPercentage'], equals(75));

      final restored = FeatureFlagConfig.fromJson(json);
      expect(restored.key, equals('ocr_receipt_parsing'));
      expect(restored.enabled, isTrue);
      expect(restored.rolloutPercentage, equals(75));
      expect(restored.payload['ocr_engine'], equals('gemini_vision_and_regex'));
    });
  });
}
