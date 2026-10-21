package com.peggy.business.profile.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.profile.converter.UserProfileConverter;
import com.peggy.business.profile.dto.UserProfileDTO;
import com.peggy.business.profile.entity.UserProfile;
import com.peggy.business.profile.service.UserProfileService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

/**
 * User spending profile endpoints, scoped to caller identified by trusted {@code X-User-Id}.
 */
@RestController
@RequestMapping("/api/user-profiles")
@RequiredArgsConstructor
public class UserProfileController {

	private final UserProfileService userProfileService;
	private final UserProfileConverter userProfileConverter;

	@GetMapping("/me")
	public BaseResponse<UserProfileDTO> getMyProfile(@RequestHeader("X-User-Id") Long userId) {
		UserProfile profile = userProfileService.getByUserId(userId);
		if (profile == null) {
			return BaseResponse.ok(null);
		}
		return BaseResponse.ok(userProfileConverter.toDto(profile));
	}

	@PutMapping("/me")
	public BaseResponse<UserProfileDTO> updateMyProfile(
			@RequestHeader("X-User-Id") Long userId,
			@Valid @RequestBody UserProfileDTO dto) {
		UserProfile entity = userProfileConverter.toEntity(dto);
		UserProfile saved = userProfileService.upsert(userId, entity);
		return BaseResponse.ok(userProfileConverter.toDto(saved));
	}
}
