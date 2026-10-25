import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/referral_model.dart';
import 'package:peggy/domain/services/referral_service.dart';
import 'package:peggy/presentation/screens/referral_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ReferralSummary testSummary;

  setUp(() {
    final now = DateTime.now();
    testSummary = ReferralSummary(
      userId: 1,
      referralCode: 'PEGGY-HERO1',
      inviteLink: 'https://peggy.app/join?ref=PEGGY-HERO1',
      shareMessage: 'Join me on Peggy!',
      totalReferrals: 2,
      activeReferrals: 2,
      pendingReferrals: 0,
      totalEarnedRewardIdr: 10000,
      claimableRewardIdr: 0,
      totalXpEarned: 500,
      currentTierName: 'Starter',
      nextTierName: 'Connector',
      nextTierTarget: 3,
      referralsRemainingForNextTier: 1,
      progressPercentage: 2 / 3,
      tiers: [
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
          claimedAt: now,
        ),
        const ReferralTier(
          tierId: 'TIER_2',
          name: 'Connector',
          requiredReferrals: 3,
          cashBonusIdr: 35000,
          xpBonus: 1500,
          perkDescription: 'Connector bonus',
          badgeIcon: 'users',
          unlocked: false,
          claimed: false,
        ),
      ],
      recentReferrals: [
        ReferralRecord(
          id: 'rec-1',
          referrerUserId: 1,
          refereeUserId: 101,
          refereeName: 'Rina Wijaya',
          maskedContact: 'rina***@gmail.com',
          referralCode: 'PEGGY-HERO1',
          status: 'COMPLETED',
          rewardEarnedIdr: 10000,
          xpEarned: 500,
          joinedAt: now,
        ),
        ReferralRecord(
          id: 'rec-2',
          referrerUserId: 1,
          refereeUserId: 102,
          refereeName: 'Budi Pratama',
          maskedContact: '+62 812-****-8821',
          referralCode: 'PEGGY-HERO1',
          status: 'ACTIVE',
          rewardEarnedIdr: 10000,
          xpEarned: 500,
          joinedAt: now,
        ),
      ],
    );

    ReferralService().resetForTest(testSummary);
  });

  testWidgets('ReferralScreen mounts and renders header, code, roadmap and tiers',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: ReferralScreen(),
      ),
    );

    // Pump to process microtasks and build content
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Verify AppBar
    expect(find.text('Referrals & Rewards'), findsOneWidget);

    // Verify Hero Card & Stats
    expect(find.text('Invite Friends, Earn Cash & XP'), findsOneWidget);
    expect(find.text('Tier: Starter'), findsOneWidget);
    expect(find.text('Friends Invited'), findsOneWidget);

    // Verify Referral Code Card
    expect(find.text('Your Referral Code'), findsOneWidget);
    expect(find.text('PEGGY-HERO1'), findsOneWidget);
    expect(find.text('Copy Link'), findsOneWidget);
    expect(find.text('Share Invite'), findsOneWidget);

    // Verify Milestone Roadmap
    expect(find.text('Milestone Progress'), findsOneWidget);
    expect(find.text('Reward Tiers Roadmap'), findsOneWidget);
    expect(find.text('Starter'), findsOneWidget);
    expect(find.text('Connector'), findsOneWidget);

    // Verify Redeem Section
    expect(find.text("Have a Friend's Code?"), findsOneWidget);

    // Verify Invited Friends List
    expect(find.textContaining('Invited Friends'), findsOneWidget);
    expect(find.text('Rina Wijaya'), findsOneWidget);
    expect(find.text('Budi Pratama'), findsOneWidget);
  });
}
