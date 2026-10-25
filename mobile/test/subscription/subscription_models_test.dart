import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/subscription_plan.dart';

void main() {
  group('Subscription Models Test', () {
    test('SubscriptionTier helper properties', () {
      expect(SubscriptionTier.free.displayName, 'Peggy Free');
      expect(SubscriptionTier.free.badgeLabel, 'FREE');
      expect(SubscriptionTier.free.pocketLimit, 3);
      expect(SubscriptionTier.free.monthlyAiCredits, 10);

      expect(SubscriptionTier.pro.displayName, 'Peggy Pro');
      expect(SubscriptionTier.pro.badgeLabel, 'PRO');
      expect(SubscriptionTier.pro.pocketLimit, 999);
      expect(SubscriptionTier.pro.monthlyAiCredits, 500);

      expect(SubscriptionTier.ultimate.displayName, 'Peggy Ultimate');
      expect(SubscriptionTier.ultimate.badgeLabel, 'ULTIMATE');
      expect(SubscriptionTier.ultimate.pocketLimit, 999);
      expect(SubscriptionTier.ultimate.monthlyAiCredits, 999999);
    });

    test('SubscriptionTier fromString parsing', () {
      expect(SubscriptionTier.fromString('pro'), SubscriptionTier.pro);
      expect(SubscriptionTier.fromString('PRO'), SubscriptionTier.pro);
      expect(SubscriptionTier.fromString('ultimate'), SubscriptionTier.ultimate);
      expect(SubscriptionTier.fromString('family'), SubscriptionTier.ultimate);
      expect(SubscriptionTier.fromString('vip'), SubscriptionTier.ultimate);
      expect(SubscriptionTier.fromString('free'), SubscriptionTier.free);
      expect(SubscriptionTier.fromString(null), SubscriptionTier.free);
      expect(SubscriptionTier.fromString('unknown'), SubscriptionTier.free);
    });

    test('UserSubscription defaultFree initializes valid free tier', () {
      final sub = UserSubscription.defaultFree(userId: 42);

      expect(sub.userId, 42);
      expect(sub.tier, SubscriptionTier.free);
      expect(sub.isFree, true);
      expect(sub.isPro, false);
      expect(sub.isUltimate, false);
      expect(sub.status, SubscriptionStatus.active);
      expect(sub.validUntil, isNull);
      expect(sub.autoRenew, false);
      expect(sub.aiCreditsUsed, 0);
      expect(sub.aiCreditsMonthlyLimit, 10);
      expect(sub.remainingAiCredits, 10);
      expect(sub.aiCreditsUsageRatio, 0.0);
    });

    test('UserSubscription serialization and deserialization', () {
      final now = DateTime.now();
      final sub = UserSubscription(
        userId: 10,
        tier: SubscriptionTier.pro,
        billingPeriod: SubscriptionBillingPeriod.yearly,
        status: SubscriptionStatus.active,
        validUntil: now.add(const Duration(days: 365)),
        autoRenew: true,
        originalPurchaseDate: now,
        orderId: 'ORD-TEST-123',
        platform: 'Google Play',
        aiCreditsUsed: 45,
        aiCreditsMonthlyLimit: 500,
        aiCreditsResetDate: now.add(const Duration(days: 20)),
      );

      final json = sub.toJson();
      expect(json['userId'], 10);
      expect(json['tier'], 'pro');
      expect(json['billingPeriod'], 'yearly');
      expect(json['orderId'], 'ORD-TEST-123');

      final deserialized = UserSubscription.fromJson(json);
      expect(deserialized.userId, 10);
      expect(deserialized.tier, SubscriptionTier.pro);
      expect(deserialized.isPro, true);
      expect(deserialized.isFree, false);
      expect(deserialized.remainingAiCredits, 455);
      expect(deserialized.orderId, 'ORD-TEST-123');
    });

    test('Default features catalog has all core domains', () {
      final features = SubscriptionFeatureItem.defaultFeatures();
      expect(features.length, greaterThanOrEqualTo(8));
      expect(features.any((f) => f.featureId == 'ai_copilot'), true);
      expect(features.any((f) => f.featureId == 'export_formats'), true);
      expect(features.any((f) => f.featureId == 'credit_bureau'), true);
      expect(features.any((f) => f.featureId == 'safe_to_spend'), true);
    });
  });
}
