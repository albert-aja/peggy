import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/domain/gamification/models/achievement_badge.dart';

void main() {
  group('AchievementBadge Model Tests', () {
    test('initializes correctly with defaults and helpers', () {
      const badge = AchievementBadge(
        id: 'test_badge',
        title: 'Test Achiever',
        description: 'Test description',
        category: AchievementCategory.milestone,
        tier: BadgeTier.gold,
        icon: Icons.star_rounded,
        xpReward: 300,
        currentProgress: 50,
        targetProgress: 100,
      );

      expect(badge.id, 'test_badge');
      expect(badge.progressRatio, 0.5);
      expect(badge.progressPercent, 50);
      expect(badge.isCompleted, false);
      expect(badge.tierName, 'Gold');
      expect(badge.categoryName, 'Milestones');
      expect(badge.tierColor, const Color(0xFFF59E0B));
    });

    test('progress ratio clamps at 1.0 when unlocked or exceeding target', () {
      const badge = AchievementBadge(
        id: 'completed_badge',
        title: 'Maxed Out',
        description: 'Completed goal',
        category: AchievementCategory.savings,
        tier: BadgeTier.diamond,
        icon: Icons.diamond_rounded,
        xpReward: 1000,
        currentProgress: 150,
        targetProgress: 100,
        isUnlocked: true,
      );

      expect(badge.progressRatio, 1.0);
      expect(badge.progressPercent, 100);
      expect(badge.isCompleted, true);
    });

    test('round-trip serialization to and from JSON', () {
      final now = DateTime.now();
      final original = AchievementBadge(
        id: 'streak_test',
        title: 'Streak Master',
        description: '7-day streak',
        category: AchievementCategory.streak,
        tier: BadgeTier.silver,
        icon: Icons.whatshot_rounded,
        xpReward: 150,
        currentProgress: 7,
        targetProgress: 7,
        isUnlocked: true,
        unlockedAt: now,
        isClaimed: true,
      );

      final json = original.toJson();
      final restored = AchievementBadge.fromJson(json);

      expect(restored.id, original.id);
      expect(restored.title, original.title);
      expect(restored.category, original.category);
      expect(restored.tier, original.tier);
      expect(restored.xpReward, original.xpReward);
      expect(restored.currentProgress, original.currentProgress);
      expect(restored.targetProgress, original.targetProgress);
      expect(restored.isUnlocked, original.isUnlocked);
      expect(restored.isClaimed, original.isClaimed);
      expect(restored.unlockedAt?.year, now.year);
    });

    test('copyWith properly mutates specified fields', () {
      const badge = AchievementBadge(
        id: 'orig',
        title: 'Original',
        description: 'Desc',
        category: AchievementCategory.budget,
        tier: BadgeTier.bronze,
        icon: Icons.savings_rounded,
        xpReward: 50,
        currentProgress: 0,
        targetProgress: 1,
      );

      final updated = badge.copyWith(
        currentProgress: 1,
        isUnlocked: true,
        isClaimed: true,
      );

      expect(updated.id, 'orig');
      expect(updated.currentProgress, 1.0);
      expect(updated.isUnlocked, true);
      expect(updated.isClaimed, true);
      expect(updated.xpReward, 50);
    });
  });
}
