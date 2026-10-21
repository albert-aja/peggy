package com.peggy.business.gamification.service;

import com.peggy.business.gamification.dto.AchievementDTO;
import com.peggy.business.gamification.dto.ClaimAchievementResponseDTO;
import com.peggy.business.gamification.dto.GamificationSummaryDTO;

import java.util.List;

public interface GamificationService {
	GamificationSummaryDTO getSummary(Long userId);
	List<AchievementDTO> listAchievements(Long userId, String category);
	ClaimAchievementResponseDTO claimAchievement(Long userId, String achievementId);
	GamificationSummaryDTO incrementStreak(Long userId);
}
