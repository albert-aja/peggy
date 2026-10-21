package com.peggy.business.gamification;

import com.peggy.business.gamification.controller.GamificationController;
import com.peggy.business.gamification.dto.AchievementDTO;
import com.peggy.business.gamification.dto.ClaimAchievementResponseDTO;
import com.peggy.business.gamification.dto.GamificationSummaryDTO;
import com.peggy.business.gamification.service.GamificationService;
import com.peggy.shared.dto.BaseResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.MockitoAnnotations;

import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class GamificationControllerTest {

	@Mock
	private GamificationService gamificationService;

	@InjectMocks
	private GamificationController gamificationController;

	@BeforeEach
	void setUp() {
		MockitoAnnotations.openMocks(this);
	}

	@Test
	void getSummary_returnsOkResponse() {
		GamificationSummaryDTO summary = GamificationSummaryDTO.builder()
				.userId(1L)
				.currentLevel(4)
				.levelTitle("Wealth Architect")
				.totalXp(1250)
				.currentStreakDays(14)
				.build();

		when(gamificationService.getSummary(1L)).thenReturn(summary);

		BaseResponse<GamificationSummaryDTO> response = gamificationController.getSummary(1L);

		assertNotNull(response);
		assertTrue(response.isSuccess());
		assertEquals("Wealth Architect", response.getData().getLevelTitle());
		verify(gamificationService, times(1)).getSummary(1L);
	}

	@Test
	void listAchievements_returnsListFiltered() {
		List<AchievementDTO> list = List.of(
				AchievementDTO.builder().id("savings_streak_7").title("7-Day Habit Builder").category("STREAK").build()
		);
		when(gamificationService.listAchievements(1L, "STREAK")).thenReturn(list);

		BaseResponse<List<AchievementDTO>> response = gamificationController.listAchievements(1L, "STREAK");

		assertNotNull(response);
		assertTrue(response.isSuccess());
		assertEquals(1, response.getData().size());
		assertEquals("savings_streak_7", response.getData().get(0).getId());
	}

	@Test
	void claimAchievement_returnsClaimResponse() {
		ClaimAchievementResponseDTO claim = ClaimAchievementResponseDTO.builder()
				.achievementId("century_club_100tx")
				.xpEarned(300)
				.newTotalXp(1550)
				.message("Claimed!")
				.build();
		when(gamificationService.claimAchievement(1L, "century_club_100tx")).thenReturn(claim);

		BaseResponse<ClaimAchievementResponseDTO> response = gamificationController.claimAchievement(1L, "century_club_100tx");

		assertNotNull(response);
		assertTrue(response.isSuccess());
		assertEquals(300, response.getData().getXpEarned());
	}
}
