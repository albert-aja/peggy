package com.peggy.business.gamification;

import com.peggy.business.gamification.dto.AchievementDTO;
import com.peggy.business.gamification.dto.ClaimAchievementResponseDTO;
import com.peggy.business.gamification.dto.GamificationSummaryDTO;
import com.peggy.business.gamification.service.GamificationService;
import com.peggy.business.gamification.service.impl.GamificationServiceImpl;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

class GamificationServiceTest {

	private GamificationService gamificationService;

	@BeforeEach
	void setUp() {
		gamificationService = new GamificationServiceImpl();
	}

	@Test
	void getSummary_returnsInitialSummaryWithLevelAndStreak() {
		GamificationSummaryDTO summary = gamificationService.getSummary(100L);

		assertNotNull(summary);
		assertEquals(100L, summary.getUserId());
		assertEquals(2, summary.getCurrentLevel()); // 425 XP -> Level 2 Budget Strategist
		assertEquals("Budget Strategist", summary.getLevelTitle());
		assertEquals(425, summary.getTotalXp());
		assertEquals(5, summary.getCurrentStreakDays());
		assertTrue(summary.getTotalBadges() > 0);
		assertTrue(summary.getUnlockedBadges() > 0);
	}

	@Test
	void listAchievements_filtersByCategoryCorrectly() {
		List<AchievementDTO> all = gamificationService.listAchievements(100L, null);
		assertFalse(all.isEmpty());

		List<AchievementDTO> streakOnly = gamificationService.listAchievements(100L, "STREAK");
		assertFalse(streakOnly.isEmpty());
		for (AchievementDTO a : streakOnly) {
			assertEquals("STREAK", a.getCategory());
		}

		List<AchievementDTO> educationOnly = gamificationService.listAchievements(100L, "EDUCATION");
		assertFalse(educationOnly.isEmpty());
		for (AchievementDTO a : educationOnly) {
			assertEquals("EDUCATION", a.getCategory());
		}
	}

	@Test
	void claimAchievement_awardsXpAndUpdatesLevel() {
		GamificationSummaryDTO before = gamificationService.getSummary(200L);
		int initialXp = before.getTotalXp();

		// Claim "savings_streak_7" which is 150 XP
		ClaimAchievementResponseDTO claim = gamificationService.claimAchievement(200L, "savings_streak_7");

		assertNotNull(claim);
		assertEquals("savings_streak_7", claim.getAchievementId());
		assertEquals(150, claim.getXpEarned());
		assertEquals(initialXp + 150, claim.getNewTotalXp());
		// 425 + 150 = 575 XP -> Level 3 "Prudent Investor"
		assertEquals(3, claim.getNewLevel());
		assertEquals("Prudent Investor", claim.getNewLevelTitle());

		// Second claim should be rejected / idempotent
		ClaimAchievementResponseDTO secondClaim = gamificationService.claimAchievement(200L, "savings_streak_7");
		assertEquals(0, secondClaim.getXpEarned());
		assertEquals("Achievement already claimed.", secondClaim.getMessage());
	}

	@Test
	void incrementStreak_advancesStreakDays() {
		GamificationSummaryDTO before = gamificationService.getSummary(300L);
		int initialStreak = before.getCurrentStreakDays();

		GamificationSummaryDTO updated = gamificationService.incrementStreak(300L);
		assertEquals(initialStreak + 1, updated.getCurrentStreakDays());
	}
}
