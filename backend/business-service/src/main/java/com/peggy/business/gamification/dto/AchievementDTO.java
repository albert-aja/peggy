package com.peggy.business.gamification.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class AchievementDTO {
	private String id;
	private String title;
	private String description;
	private String category; // STREAK, MILESTONE, BUDGET, AQUASCAPE, EDUCATION, SAVINGS
	private String tier; // BRONZE, SILVER, GOLD, PLATINUM, DIAMOND
	private String icon;
	private Integer xpReward;
	private Double currentProgress;
	private Double targetProgress;
	private Boolean isUnlocked;
	private LocalDateTime unlockedAt;
	private Boolean isSecret;
}
