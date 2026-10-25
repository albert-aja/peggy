package com.peggy.business.common.timezone;

import com.peggy.shared.dto.BaseResponse;
import com.peggy.business.common.timezone.controller.TimezoneController;
import com.peggy.business.common.timezone.dto.CurrentTimezoneInfoDTO;
import com.peggy.business.common.timezone.dto.TimezoneDescriptorDTO;
import com.peggy.business.profile.entity.UserProfile;
import com.peggy.business.profile.service.UserProfileService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class TimezoneControllerTest {

	@Mock
	private TimezoneService timezoneService;

	@Mock
	private UserProfileService userProfileService;

	private TimezoneController controller;

	@BeforeEach
	void setUp() {
		controller = new TimezoneController(timezoneService, userProfileService);
	}

	@Test
	@DisplayName("getAvailableTimezones returns list of descriptors")
	void testGetAvailableTimezones() {
		when(timezoneService.getAvailableTimezones()).thenReturn(List.of(
				TimezoneDescriptorDTO.builder().id("Asia/Jakarta").name("Asia/Jakarta (+07:00)").build()
		));

		BaseResponse<List<TimezoneDescriptorDTO>> response = controller.getAvailableTimezones();
		assertNotNull(response);
		assertTrue(response.isSuccess());
		assertEquals(1, response.getData().size());
		assertEquals("Asia/Jakarta", response.getData().get(0).getId());
	}

	@Test
	@DisplayName("getCurrentTimezone returns current context info")
	void testGetCurrentTimezone() {
		CurrentTimezoneInfoDTO info = CurrentTimezoneInfoDTO.builder()
				.zoneId("Asia/Jakarta")
				.utcTime(LocalDateTime.now())
				.localTime(LocalDateTime.now().plusHours(7))
				.offset("+07:00")
				.build();

		when(timezoneService.getCurrentTimezoneInfo()).thenReturn(info);

		BaseResponse<CurrentTimezoneInfoDTO> response = controller.getCurrentTimezone();
		assertNotNull(response);
		assertEquals("Asia/Jakarta", response.getData().getZoneId());
	}

	@Test
	@DisplayName("setTimezonePreference validates zone and updates UserProfile")
	void testSetTimezonePreference() {
		Long userId = 100L;
		UserProfile profile = new UserProfile();
		profile.setUserId(userId);

		when(userProfileService.getByUserId(userId)).thenReturn(profile);
		when(timezoneService.getCurrentTimezoneInfo()).thenReturn(
				CurrentTimezoneInfoDTO.builder().zoneId("Asia/Jakarta").offset("+07:00").build()
		);

		BaseResponse<CurrentTimezoneInfoDTO> response = controller.setTimezonePreference(
				userId, Map.of("timezone", "WIB") // alias WIB should resolve to Asia/Jakarta
		);

		assertNotNull(response);
		verify(userProfileService).upsert(eq(userId), any(UserProfile.class));
		assertEquals("Asia/Jakarta", profile.getTimezone());
	}
}
