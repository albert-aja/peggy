package com.peggy.business.gamification.controller;

import com.peggy.business.gamification.dto.AchievementDTO;
import com.peggy.business.gamification.dto.ClaimAchievementResponseDTO;
import com.peggy.business.gamification.dto.GamificationSummaryDTO;
import com.peggy.business.gamification.service.GamificationService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/gamification")
@RequiredArgsConstructor
public class GamificationController {

	private final GamificationService gamificationService;

	@GetMapping("/summary")
	public BaseResponse<GamificationSummaryDTO> getSummary(
			@RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId) {
		return BaseResponse.ok(gamificationService.getSummary(userId));
	}

	@GetMapping("/achievements")
	public BaseResponse<List<AchievementDTO>> listAchievements(
			@RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId,
			@RequestParam(required = false) String category) {
		return BaseResponse.ok(gamificationService.listAchievements(userId, category));
	}

	@PostMapping("/achievements/{id}/claim")
	public BaseResponse<ClaimAchievementResponseDTO> claimAchievement(
			@RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId,
			@PathVariable String id) {
		return BaseResponse.ok(gamificationService.claimAchievement(userId, id));
	}

	@PostMapping("/streak/increment")
	public BaseResponse<GamificationSummaryDTO> incrementStreak(
			@RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId) {
		return BaseResponse.ok(gamificationService.incrementStreak(userId));
	}
}
