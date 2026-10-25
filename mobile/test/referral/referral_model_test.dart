import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/referral_model.dart';

void main() {
  group('ReferralTier Model Tests', () {
    test('JSON round-trip serialization', () {
      final now = DateTime.now();
      final tier = ReferralTier(
        tierId: 'TIER_2',
        name: 'Connector',
        requiredReferrals: 3,
        cashBonusIdr: 35000,
        xpBonus: 1500,
        perkDescription: '35,000 IDR Cash + 1,500 XP + 7 Days Free Pro',
        badgeIcon: 'users',
        unlocked: true,
        claimed: true,
        claimedAt: now,
      );

      final json = tier.toJson();
      expect(json['tierId'], 'TIER_2');
      expect(json['name'], 'Connector');
      expect(json['requiredReferrals'], 3);
      expect(json['cashBonusIdr'], 35000);
      expect(json['xpBonus'], 1500);
      expect(json['unlocked'], true);
      expect(json['claimed'], true);

      final restored = ReferralTier.fromJson(json);
      expect(restored.tierId, 'TIER_2');
      expect(restored.name, 'Connector');
      expect(restored.requiredReferrals, 3);
      expect(restored.cashBonusIdr, 35000);
      expect(restored.xpBonus, 1500);
      expect(restored.unlocked, true);
      expect(restored.claimed, true);
      expect(restored.iconData, isNotNull);
      expect(restored.tierColor, isNotNull);
    });

    test('Defaults on empty JSON', () {
      final tier = ReferralTier.fromJson({});
      expect(tier.name, 'Tier');
      expect(tier.requiredReferrals, 1);
      expect(tier.cashBonusIdr, 0);
      expect(tier.unlocked, false);
      expect(tier.claimed, false);
    });
  });

  group('ReferralRecord Model Tests', () {
    test('JSON round-trip serialization and isCompleted getter', () {
      final now = DateTime.now();
      final record = ReferralRecord(
        id: 'rec-123',
        referrerUserId: 1,
        refereeUserId: 99,
        refereeName: 'Ahmad Faiz',
        maskedContact: 'ahmad***@gmail.com',
        referralCode: 'PEGGY-HERO1',
        status: 'COMPLETED',
        rewardEarnedIdr: 10000,
        xpEarned: 500,
        joinedAt: now,
      );

      final json = record.toJson();
      expect(json['id'], 'rec-123');
      expect(json['refereeName'], 'Ahmad Faiz');
      expect(json['status'], 'COMPLETED');

      final restored = ReferralRecord.fromJson(json);
      expect(restored.id, 'rec-123');
      expect(restored.refereeName, 'Ahmad Faiz');
      expect(restored.isCompleted, true);
    });
  });

  group('ReferralSummary Model Tests', () {
    test('JSON round-trip and copyWith', () {
      final summary = ReferralSummary(
        userId: 1,
        referralCode: 'PEGGY-HERO1',
        inviteLink: 'https://peggy.app/join?ref=PEGGY-HERO1',
        shareMessage: 'Join me on Peggy!',
        totalReferrals: 4,
        activeReferrals: 3,
        pendingReferrals: 1,
        totalEarnedRewardIdr: 45000,
        claimableRewardIdr: 35000,
        totalXpEarned: 2000,
        currentTierName: 'Connector',
        nextTierName: 'Ambassador',
        nextTierTarget: 5,
        referralsRemainingForNextTier: 2,
        progressPercentage: 0.6,
        tiers: const [
          ReferralTier(
            tierId: 'TIER_1',
            name: 'Starter',
            requiredReferrals: 1,
            cashBonusIdr: 10000,
            xpBonus: 500,
            perkDescription: 'Starter bonus',
            badgeIcon: 'gift',
            unlocked: true,
            claimed: true,
          ),
        ],
        recentReferrals: [],
        hasRedeemedCode: true,
        redeemedCode: 'PEGGY-FRIEND8',
      );

      final json = summary.toJson();
      final restored = ReferralSummary.fromJson(json);

      expect(restored.userId, 1);
      expect(restored.referralCode, 'PEGGY-HERO1');
      expect(restored.activeReferrals, 3);
      expect(restored.hasRedeemedCode, true);
      expect(restored.redeemedCode, 'PEGGY-FRIEND8');
      expect(restored.tiers.length, 1);

      final updated = summary.copyWith(activeReferrals: 4, referralsRemainingForNextTier: 1);
      expect(updated.activeReferrals, 4);
      expect(updated.referralsRemainingForNextTier, 1);
      expect(updated.referralCode, 'PEGGY-HERO1');
    });
  });
}
