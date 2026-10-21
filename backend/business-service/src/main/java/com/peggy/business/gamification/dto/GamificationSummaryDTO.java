package com.peggy.business.gamification.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class GamificationSummaryDTO {
	private Long userId;
	private Integer currentLevel;
	private String levelTitle;
	private Integer totalXp;
	private Integer currentLevelXp;
	private Integer nextLevelXp;
	private Double levelProgressRatio;
	private Integer currentStreakDays;
	private Integer totalBadges;
	private Integer unlockedBadges;
	private List<AchievementDTO> recentUnlocked;
}
