package com.peggy.business.common.timezone.controller;

import com.peggy.shared.dto.BaseResponse;
import com.peggy.business.common.timezone.TimezoneFilter;
import com.peggy.business.common.timezone.TimezoneService;
import com.peggy.business.common.timezone.dto.CurrentTimezoneInfoDTO;
import com.peggy.business.common.timezone.dto.TimezoneDescriptorDTO;
import com.peggy.business.profile.entity.UserProfile;
import com.peggy.business.profile.service.UserProfileService;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.time.ZoneId;
import java.util.List;
import java.util.Map;

/**
 * Endpoints for discovering supported system timezones, querying current request
 * timezone evaluation, and configuring user timezone preferences.
 */
@RestController
@RequestMapping("/api/timezones")
@RequiredArgsConstructor
public class TimezoneController {

	private final TimezoneService timezoneService;
	private final UserProfileService userProfileService;

	@GetMapping
	public BaseResponse<List<TimezoneDescriptorDTO>> getAvailableTimezones() {
		return BaseResponse.ok(timezoneService.getAvailableTimezones());
	}

	@GetMapping("/current")
	public BaseResponse<CurrentTimezoneInfoDTO> getCurrentTimezone() {
		return BaseResponse.ok(timezoneService.getCurrentTimezoneInfo());
	}

	@PostMapping("/preference")
	public BaseResponse<CurrentTimezoneInfoDTO> setTimezonePreference(
			@RequestHeader("X-User-Id") Long userId,
			@RequestBody Map<String, String> payload) {
		String timezone = payload.get("timezone");
		ZoneId validated = TimezoneFilter.resolveZoneId(timezone);

		UserProfile profile = userProfileService.getByUserId(userId);
		if (profile == null) {
			profile = new UserProfile();
			profile.setUserId(userId);
		}
		profile.setTimezone(validated.getId());
		userProfileService.upsert(userId, profile);

		return BaseResponse.ok(timezoneService.getCurrentTimezoneInfo());
	}
}
