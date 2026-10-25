import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/domain/services/referral_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ReferralService service;

  setUp(() {
    service = ReferralService();
    service.resetForTest(null);
  });

  group('ReferralService Tests', () {
    test('getSummary returns complete summary with 4 tiers', () async {
      final summary = await service.getSummary(forceRefresh: true);

      expect(summary.userId, 1);
      expect(summary.referralCode, 'PEGGY-HERO1');
      expect(summary.tiers.length, 4);
      expect(summary.tiers[0].name, 'Starter');
      expect(summary.tiers[1].name, 'Connector');
      expect(summary.tiers[2].name, 'Ambassador');
      expect(summary.tiers[3].name, 'Legend');
      expect(summary.activeReferrals, 2);
      expect(summary.recentReferrals.length, 2);
    });

    test('redeemCode rejects self-referral', () async {
      await service.getSummary();

      expect(
        () => service.redeemCode('PEGGY-HERO1'),
        throwsA(predicate((e) => e.toString().contains('own referral code'))),
      );
    });

    test('redeemCode succeeds on valid friend code and prevents duplicate', () async {
      await service.getSummary();

      final result = await service.redeemCode('PEGGY-FRIEND99');
      expect(result['success'], true);
      expect(result['bonusRewardIdr'], 10000);
      expect(result['bonusXp'], 500);

      // Check updated cache
      final updated = await service.getSummary();
      expect(updated.hasRedeemedCode, true);
      expect(updated.redeemedCode, 'PEGGY-FRIEND99');

      // Attempting second redemption should fail
      expect(
        () => service.redeemCode('PEGGY-ANOTHER'),
        throwsA(predicate((e) => e.toString().contains('already redeemed'))),
      );
    });

    test('claimTierReward fails when tier is locked', () async {
      await service.getSummary();

      expect(
        () => service.claimTierReward('TIER_4'),
        throwsA(predicate((e) => e.toString().contains('not unlocked yet'))),
      );
    });

    test('claimTierReward fails when already claimed', () async {
      await service.getSummary();

      // TIER_1 is already claimed in the initial summary
      expect(
        () => service.claimTierReward('TIER_1'),
        throwsA(predicate((e) => e.toString().contains('already claimed'))),
      );
    });
  });
}
