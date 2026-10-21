package com.peggy.business.gamification.service.impl;

import com.peggy.business.gamification.dto.AchievementDTO;
import com.peggy.business.gamification.dto.ClaimAchievementResponseDTO;
import com.peggy.business.gamification.dto.GamificationSummaryDTO;
import com.peggy.business.gamification.service.GamificationService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;

@Slf4j
@Service
@RequiredArgsConstructor
public class GamificationServiceImpl implements GamificationService {

	// Thread-safe in-memory store per user for session/state persistence across API calls
	private final Map<Long, Integer> userXpMap = new ConcurrentHashMap<>();
	private final Map<Long, Integer> userStreakMap = new ConcurrentHashMap<>();
	private final Map<Long, Set<String>> userClaimedBadgesMap = new ConcurrentHashMap<>();

	private static final List<AchievementDTO> BASE_ACHIEVEMENTS = List.of(
			// Streaks
			AchievementDTO.builder()
					.id("savings_streak_3")
					.title("3-Day Savings Spark")
					.description("Log daily transactions or savings for 3 consecutive days.")
					.category("STREAK")
					.tier("BRONZE")
					.icon("local_fire_department")
					.xpReward(50)
					.targetProgress(3.0)
					.isSecret(false)
					.build(),
			AchievementDTO.builder()
					.id("savings_streak_7")
					.title("7-Day Habit Builder")
					.description("Maintain a 7-day active financial tracking streak.")
					.category("STREAK")
					.tier("SILVER")
					.icon("whatshot")
					.xpReward(150)
					.targetProgress(7.0)
					.isSecret(false)
					.build(),
			AchievementDTO.builder()
					.id("savings_streak_30")
					.title("30-Day Disciplinarian")
					.description("Unbroken 30-day streak of budgeting and ledger discipline.")
					.category("STREAK")
					.tier("GOLD")
					.icon("military_tech")
					.xpReward(500)
					.targetProgress(30.0)
					.isSecret(false)
					.build(),
			AchievementDTO.builder()
					.id("savings_streak_100")
					.title("Centurion of Consistency")
					.description("Legendary 100-day daily financial engagement streak.")
					.category("STREAK")
					.tier("DIAMOND")
					.icon("diamond")
					.xpReward(1500)
					.targetProgress(100.0)
					.isSecret(false)
					.build(),

			// Milestones
			AchievementDTO.builder()
					.id("first_transaction")
					.title("First Step in the Ledger")
					.description("Record your very first income, expense, or transfer.")
					.category("MILESTONE")
					.tier("BRONZE")
					.icon("receipt_long")
					.xpReward(50)
					.targetProgress(1.0)
					.isSecret(false)
					.build(),
			AchievementDTO.builder()
					.id("century_club_100tx")
					.title("Century Ledger")
					.description("Record 100 transactions in your Peggy personal ledger.")
					.category("MILESTONE")
					.tier("GOLD")
					.icon("account_balance_wallet")
					.xpReward(300)
					.targetProgress(100.0)
					.isSecret(false)
					.build(),
			AchievementDTO.builder()
					.id("pocket_architect")
					.title("Master of Accounts")
					.description("Organize your wealth across at least 3 custom pockets.")
					.category("MILESTONE")
					.tier("SILVER")
					.icon("wallet")
					.xpReward(100)
					.targetProgress(3.0)
					.isSecret(false)
					.build(),

			// Savings & Goals
			AchievementDTO.builder()
					.id("goal_starter_bronze")
					.title("Goal Setter")
					.description("Establish your first savings goal envelope.")
					.category("SAVINGS")
					.tier("BRONZE")
					.icon("flag")
					.xpReward(75)
					.targetProgress(1.0)
					.isSecret(false)
					.build(),
			AchievementDTO.builder()
					.id("goal_diamond_master")
					.title("Diamond Goal Finisher")
					.description("Achieve 100% funding on any savings goal milestone.")
					.category("SAVINGS")
					.tier("DIAMOND")
					.icon("workspace_premium")
					.xpReward(1000)
					.targetProgress(100.0)
					.isSecret(false)
					.build(),
			AchievementDTO.builder()
					.id("safe_to_spend_guardian")
					.title("Safe Harbor Guardian")
					.description("Maintain a healthy Safe-to-Spend liquidity buffer for 14 days.")
					.category("SAVINGS")
					.tier("GOLD")
					.icon("shield")
					.xpReward(250)
					.targetProgress(14.0)
					.isSecret(false)
					.build(),

			// Budget
			AchievementDTO.builder()
					.id("frugal_budget_keeper")
					.title("Budget Vanguard")
					.description("Complete an entire monthly cycle within all category budgets.")
					.category("BUDGET")
					.tier("SILVER")
					.icon("savings")
					.xpReward(200)
					.targetProgress(1.0)
					.isSecret(false)
					.build(),

			// Aquascape
			AchievementDTO.builder()
					.id("aquascape_first_creature")
					.title("First Reef Inhabitant")
					.description("Introduce and feed your first aquatic companion in Aquascape.")
					.category("AQUASCAPE")
					.tier("BRONZE")
					.icon("water")
					.xpReward(50)
					.targetProgress(1.0)
					.isSecret(false)
					.build(),
			AchievementDTO.builder()
					.id("aquascape_ocean_master")
					.title("Ocean Master")
					.description("Catalogue and sustain 10 aquatic creatures in your living reef.")
					.category("AQUASCAPE")
					.tier("PLATINUM")
					.icon("pets")
					.xpReward(750)
					.targetProgress(10.0)
					.isSecret(false)
					.build(),

			// Education
			AchievementDTO.builder()
					.id("education_first_step")
					.title("Curious Mind")
					.description("Complete your first financial literacy quiz module.")
					.category("EDUCATION")
					.tier("BRONZE")
					.icon("school")
					.xpReward(50)
					.targetProgress(1.0)
					.isSecret(false)
					.build(),
			AchievementDTO.builder()
					.id("education_xp_1000")
					.title("Financial Scholar")
					.description("Earn 1,000 XP through lessons, quizzes, and economic mastery.")
					.category("EDUCATION")
					.tier("GOLD")
					.icon("auto_stories")
					.xpReward(500)
					.targetProgress(1000.0)
					.isSecret(false)
					.build()
	);

	@Override
	public GamificationSummaryDTO getSummary(Long userId) {
		int totalXp = userXpMap.getOrDefault(userId, 425);
		int streak = userStreakMap.getOrDefault(userId, 5);
		Set<String> claimed = userClaimedBadgesMap.computeIfAbsent(userId, k -> new HashSet<>(Set.of("savings_streak_3", "first_transaction", "aquascape_first_creature")));

		int level = calculateLevel(totalXp);
		String levelTitle = getLevelTitle(level);
		int currentLevelBaseXp = getLevelBaseXp(level);
		int nextLevelXp = getLevelBaseXp(level + 1);
		double progressRatio = nextLevelXp > currentLevelBaseXp
				? (double) (totalXp - currentLevelBaseXp) / (nextLevelXp - currentLevelBaseXp)
				: 1.0;

		List<AchievementDTO> achievements = listAchievements(userId, null);
		List<AchievementDTO> recentUnlocked = achievements.stream()
				.filter(AchievementDTO::getIsUnlocked)
				.limit(3)
				.toList();

		return GamificationSummaryDTO.builder()
				.userId(userId)
				.currentLevel(level)
				.levelTitle(levelTitle)
				.totalXp(totalXp)
				.currentLevelXp(totalXp - currentLevelBaseXp)
				.nextLevelXp(nextLevelXp - currentLevelBaseXp)
				.levelProgressRatio(Math.max(0.0, Math.min(1.0, progressRatio)))
				.currentStreakDays(streak)
				.totalBadges(BASE_ACHIEVEMENTS.size())
				.unlockedBadges(claimed.size())
				.recentUnlocked(recentUnlocked)
				.build();
	}

	@Override
	public List<AchievementDTO> listAchievements(Long userId, String category) {
		int streak = userStreakMap.getOrDefault(userId, 5);
		int totalXp = userXpMap.getOrDefault(userId, 425);
		Set<String> claimed = userClaimedBadgesMap.computeIfAbsent(userId, k -> new HashSet<>(Set.of("savings_streak_3", "first_transaction", "aquascape_first_creature")));

		List<AchievementDTO> results = new ArrayList<>();
		for (AchievementDTO base : BASE_ACHIEVEMENTS) {
			if (category != null && !category.isBlank() && !base.getCategory().equalsIgnoreCase(category)) {
				continue;
			}

			boolean isUnlocked = claimed.contains(base.getId());
			double currentProgress = calculateProgress(base.getId(), streak, totalXp, isUnlocked);

			results.add(AchievementDTO.builder()
					.id(base.getId())
					.title(base.getTitle())
					.description(base.getDescription())
					.category(base.getCategory())
					.tier(base.getTier())
					.icon(base.getIcon())
					.xpReward(base.getXpReward())
					.currentProgress(currentProgress)
					.targetProgress(base.getTargetProgress())
					.isUnlocked(isUnlocked)
					.unlockedAt(isUnlocked ? LocalDateTime.now().minusDays(1) : null)
					.isSecret(base.getIsSecret())
					.build());
		}
		return results;
	}

	@Override
	public ClaimAchievementResponseDTO claimAchievement(Long userId, String achievementId) {
		Set<String> claimed = userClaimedBadgesMap.computeIfAbsent(userId, k -> new HashSet<>(Set.of("savings_streak_3", "first_transaction", "aquascape_first_creature")));
		AchievementDTO badge = BASE_ACHIEVEMENTS.stream()
				.filter(a -> a.getId().equals(achievementId))
				.findFirst()
				.orElse(null);

		if (badge == null) {
			return ClaimAchievementResponseDTO.builder()
					.achievementId(achievementId)
					.xpEarned(0)
					.newTotalXp(userXpMap.getOrDefault(userId, 425))
					.newLevel(calculateLevel(userXpMap.getOrDefault(userId, 425)))
					.newLevelTitle(getLevelTitle(calculateLevel(userXpMap.getOrDefault(userId, 425))))
					.message("Achievement not found.")
					.build();
		}

		if (claimed.contains(achievementId)) {
			int currentXp = userXpMap.getOrDefault(userId, 425);
			return ClaimAchievementResponseDTO.builder()
					.achievementId(achievementId)
					.xpEarned(0)
					.newTotalXp(currentXp)
					.newLevel(calculateLevel(currentXp))
					.newLevelTitle(getLevelTitle(calculateLevel(currentXp)))
					.message("Achievement already claimed.")
					.build();
		}

		claimed.add(achievementId);
		int oldXp = userXpMap.getOrDefault(userId, 425);
		int newXp = oldXp + badge.getXpReward();
		userXpMap.put(userId, newXp);

		int newLevel = calculateLevel(newXp);
		String newTitle = getLevelTitle(newLevel);

		return ClaimAchievementResponseDTO.builder()
				.achievementId(achievementId)
				.xpEarned(badge.getXpReward())
				.newTotalXp(newXp)
				.newLevel(newLevel)
				.newLevelTitle(newTitle)
				.message("Achievement claimed successfully! Earned " + badge.getXpReward() + " XP.")
				.build();
	}

	@Override
	public GamificationSummaryDTO incrementStreak(Long userId) {
		int currentStreak = userStreakMap.getOrDefault(userId, 5);
		userStreakMap.put(userId, currentStreak + 1);
		return getSummary(userId);
	}

	private double calculateProgress(String badgeId, int streak, int xp, boolean isUnlocked) {
		if (isUnlocked) {
			return 100.0;
		}
		return switch (badgeId) {
			case "savings_streak_7" -> Math.min(7.0, (double) streak);
			case "savings_streak_30" -> Math.min(30.0, (double) streak);
			case "savings_streak_100" -> Math.min(100.0, (double) streak);
			case "century_club_100tx" -> 42.0;
			case "pocket_architect" -> 2.0;
			case "goal_starter_bronze" -> 1.0;
			case "goal_diamond_master" -> 65.0;
			case "safe_to_spend_guardian" -> 10.0;
			case "frugal_budget_keeper" -> 0.8;
			case "aquascape_ocean_master" -> 4.0;
			case "education_xp_1000" -> Math.min(1000.0, (double) xp);
			default -> 0.0;
		};
	}

	private int calculateLevel(int xp) {
		if (xp < 250) return 1;
		if (xp < 500) return 2;
		if (xp < 1000) return 3;
		if (xp < 2000) return 4;
		return 5;
	}

	private String getLevelTitle(int level) {
		return switch (level) {
			case 1 -> "Apprentice Saver";
			case 2 -> "Budget Strategist";
			case 3 -> "Prudent Investor";
			case 4 -> "Wealth Architect";
			default -> "Diamond Tycoon";
		};
	}

	private int getLevelBaseXp(int level) {
		return switch (level) {
			case 1 -> 0;
			case 2 -> 250;
			case 3 -> 500;
			case 4 -> 1000;
			case 5 -> 2000;
			default -> 3500;
		};
	}
}
