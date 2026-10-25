import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/models/subscription_plan.dart';
import 'package:peggy/domain/services/subscription_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SubscriptionService service;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    service = SubscriptionService();
    service.resetForTest(UserSubscription.defaultFree(userId: 1));
  });

  group('SubscriptionService Tests', () {
    test('Default user is Free with 10 AI credits', () {
      expect(service.isFree, true);
      expect(service.isPro, false);
      expect(service.isUltimate, false);
      expect(service.currentSubscription.remainingAiCredits, 10);
      expect(service.canUseAiCredit(), true);
    });

    test('Consuming AI credits decrements counter correctly', () async {
      final success1 = await service.consumeAiCredit(count: 3);
      expect(success1, true);
      expect(service.currentSubscription.aiCreditsUsed, 3);
      expect(service.currentSubscription.remainingAiCredits, 7);

      final success2 = await service.consumeAiCredit(count: 7);
      expect(success2, true);
      expect(service.currentSubscription.remainingAiCredits, 0);

      // Next attempt should fail due to quota exhaustion
      expect(service.canUseAiCredit(), false);
      final success3 = await service.consumeAiCredit(count: 1);
      expect(success3, false);
    });

    test('Feature gate respects tier rules', () {
      // Free tier
      expect(service.hasFeature('pockets'), true);
      expect(service.hasFeature('safe_to_spend'), true);
      expect(service.hasFeature('export_formats'), false);
      expect(service.hasFeature('credit_bureau'), false);
      expect(service.hasFeature('custom_themes'), false);

      // Pro tier
      service.setTierForDebug(SubscriptionTier.pro);
      expect(service.hasFeature('export_formats'), true);
      expect(service.hasFeature('credit_bureau'), true);
      expect(service.hasFeature('custom_themes'), true);
    });

    test('simulateUpgrade properly sets Pro tier and limits', () async {
      final updated = await service.simulateUpgrade(
        tier: SubscriptionTier.pro,
        period: SubscriptionBillingPeriod.yearly,
        platform: 'Google Play Simulator',
      );

      expect(updated.tier, SubscriptionTier.pro);
      expect(updated.isPro, true);
      expect(updated.aiCreditsMonthlyLimit, 500);
      expect(updated.aiCreditsUsed, 0);
      expect(updated.remainingAiCredits, 500);
      expect(updated.validUntil, isNotNull);
      expect(service.isPro, true);
    });

    test('redeemPromoCode unlocks Pro and VIP tiers', () async {
      // 1 Month Pro Promo
      final res1 = await service.redeemPromoCode('PEGGYPRO2026');
      expect(res1['success'], true);
      expect(service.isPro, true);
      expect(service.currentSubscription.tier, SubscriptionTier.pro);

      // Reset to Free
      service.resetForTest(UserSubscription.defaultFree(userId: 1));
      expect(service.isPro, false);

      // VIP Lifetime Promo
      final res2 = await service.redeemPromoCode('VIPLIFETIME');
      expect(res2['success'], true);
      expect(service.isUltimate, true);
      expect(service.isPro, true);
      expect(service.currentSubscription.tier, SubscriptionTier.ultimate);

      // Invalid Promo Code should throw
      expect(
        () => service.redeemPromoCode('BOGUS_CODE_123'),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('simulateCancelAutoRenew toggles autoRenew off', () async {
      await service.simulateUpgrade(
        tier: SubscriptionTier.pro,
        period: SubscriptionBillingPeriod.monthly,
      );
      expect(service.currentSubscription.autoRenew, true);

      final cancelled = await service.simulateCancelAutoRenew();
      expect(cancelled.autoRenew, false);
      expect(service.currentSubscription.autoRenew, false);
    });

    test('simulateRestorePurchases restores Pro tier for Free user', () async {
      expect(service.isFree, true);
      final restored = await service.simulateRestorePurchases();

      expect(restored.isPro, true);
      expect(restored.tier, SubscriptionTier.pro);
      expect(restored.platform.contains('Restored'), true);
    });
  });
}
