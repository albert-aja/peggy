import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/domain/gamification/models/achievement_badge.dart';
import 'package:peggy/presentation/screens/achievements_screen.dart';
import 'package:peggy/presentation/widgets/achievement_badge_card.dart';
import 'package:peggy/presentation/widgets/achievement_detail_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Gamification Widgets Tests', () {
    testWidgets('AchievementBadgeCard displays badge title, tier, XP, and triggers onTap', (tester) async {
      bool tapped = false;
      const testBadge = AchievementBadge(
        id: 'test_card_badge',
        title: 'Century Ledger',
        description: 'Record 100 verified transactions across accounts.',
        category: AchievementCategory.milestone,
        tier: BadgeTier.gold,
        icon: Icons.account_balance_wallet_rounded,
        xpReward: 300,
        currentProgress: 42,
        targetProgress: 100,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AchievementBadgeCard(
              badge: testBadge,
              onTap: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Century Ledger'), findsOneWidget);
      expect(find.text('GOLD'), findsOneWidget);
      expect(find.text('+300 XP'), findsOneWidget);
      expect(find.text('42/100'), findsOneWidget);

      await tester.tap(find.byType(AchievementBadgeCard));
      expect(tapped, true);
    });

    testWidgets('AchievementDetailSheet renders criteria, progress, and close button', (tester) async {
      const testBadge = AchievementBadge(
        id: 'sheet_badge',
        title: '3-Day Savings Spark',
        description: 'Log daily transactions or savings for 3 consecutive days.',
        category: AchievementCategory.streak,
        tier: BadgeTier.bronze,
        icon: Icons.local_fire_department_rounded,
        xpReward: 50,
        currentProgress: 3,
        targetProgress: 3,
        isUnlocked: true,
        isClaimed: true,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AchievementDetailSheet(badge: testBadge),
          ),
        ),
      );

      expect(find.text('3-Day Savings Spark'), findsOneWidget);
      expect(find.text('BRONZE TIER'), findsOneWidget);
      expect(find.text('Streaks'), findsOneWidget);
      expect(find.text('Status: Unlocked 🎉'), findsOneWidget);
      expect(find.text('Close'), findsOneWidget);
    });

    testWidgets('AchievementsScreen renders Gamification Profile and badge list', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: AchievementsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Achievements & Badges'), findsOneWidget);
      expect(find.text('Savings Streak'), findsOneWidget);
      expect(find.text('Badges Unlocked'), findsOneWidget);
      expect(find.text('Gamification XP'), findsOneWidget);
      expect(find.text('All Domains'), findsOneWidget);
      expect(find.text('🔥 Streaks'), findsOneWidget);
    });
  });
}
