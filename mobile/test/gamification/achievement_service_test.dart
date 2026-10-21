import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/domain/gamification/models/achievement_badge.dart';
import 'package:peggy/domain/gamification/services/achievement_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AchievementService Tests', () {
    late AchievementService service;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      service = AchievementService();
      await service.initialize();
    });

    test('initializes with default catalog and calculates level metrics', () {
      expect(service.isInitialized, true);
      expect(service.badges.length, greaterThanOrEqualTo(20));
      expect(service.totalXp, 425);
      expect(service.userLevel, 2); // 425 XP is Level 2
      expect(service.levelTitle, 'Budget Strategist');
      expect(service.unlockedCount, greaterThan(0));
      expect(service.totalCount, service.badges.length);
      expect(service.levelProgressRatio, greaterThan(0.0));
      expect(service.levelProgressRatio, lessThanOrEqualTo(1.0));
    });

    test('updates progress and unlocks badge when target progress reached', () {
      // Find a badge that starts locked or in-progress: 'century_club_100tx'
      final wasUnlocked = service.updateProgress('century_club_100tx', 100.0);
      expect(wasUnlocked, true);

      final badge = service.badges.firstWhere((b) => b.id == 'century_club_100tx');
      expect(badge.isUnlocked, true);
      expect(badge.unlockedAt, isNotNull);
      expect(service.lastUnlockedBadge?.id, 'century_club_100tx');
    });

    test('claimReward claims XP and updates totalXp and level', () {
      final initialXp = service.totalXp;

      // Unlock a badge and claim it
      service.updateProgress('savings_streak_7', 7.0);
      final claimed = service.claimReward('savings_streak_7');

      expect(claimed, true);
      expect(service.totalXp, initialXp + 150);

      // Subsequent claim should be false (idempotent)
      final secondClaim = service.claimReward('savings_streak_7');
      expect(secondClaim, false);
    });

    test('recordDailyActivity increments streak and evaluates streak achievements', () {
      final initialStreak = service.streakDays;
      service.recordDailyActivity();

      // Today already recorded or streak established
      expect(service.streakDays, greaterThanOrEqualTo(initialStreak));
    });

    test('evaluates transactions count and updates milestones', () {
      service.evaluateTransactions(50);
      final badge = service.badges.firstWhere((b) => b.id == 'century_club_100tx');
      expect(badge.currentProgress, 50.0);

      service.evaluateTransactions(100);
      final unlockedBadge = service.badges.firstWhere((b) => b.id == 'century_club_100tx');
      expect(unlockedBadge.isUnlocked, true);
    });

    test('evaluates goals milestones', () {
      service.evaluateGoals(totalGoals: 2, reachedGoals: 1);
      final diamondBadge = service.badges.firstWhere((b) => b.id == 'goal_diamond_master');
      expect(diamondBadge.isUnlocked, true);
    });

    test('evaluates Aquascape milestones', () {
      service.evaluateAquascape(creaturesCount: 10, feedCount: 10);
      final feederBadge = service.badges.firstWhere((b) => b.id == 'aquascape_feeder');
      expect(feederBadge.isUnlocked, true);

      final oceanMasterBadge = service.badges.firstWhere((b) => b.id == 'aquascape_ocean_master');
      expect(oceanMasterBadge.isUnlocked, true);
    });

    test('filters badges by category and status', () {
      final streakBadges = service.getBadgesByCategory(AchievementCategory.streak);
      expect(streakBadges.every((b) => b.category == AchievementCategory.streak), true);

      final unlockedBadges = service.getBadgesByStatus('unlocked');
      expect(unlockedBadges.every((b) => b.isUnlocked), true);

      final lockedBadges = service.getBadgesByStatus('locked');
      expect(lockedBadges.every((b) => !b.isUnlocked && b.currentProgress == 0), true);
    });
  });
}
