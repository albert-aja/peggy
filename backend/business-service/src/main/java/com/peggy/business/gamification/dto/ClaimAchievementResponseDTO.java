package com.peggy.business.gamification.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ClaimAchievementResponseDTO {
	private String achievementId;
	private Integer xpEarned;
	private Integer newTotalXp;
	private Integer newLevel;
	private String newLevelTitle;
	private String message;
}
