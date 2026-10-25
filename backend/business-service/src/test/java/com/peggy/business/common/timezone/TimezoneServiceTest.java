package com.peggy.business.common.timezone;

import com.peggy.business.common.timezone.dto.CurrentTimezoneInfoDTO;
import com.peggy.business.common.timezone.dto.TimezoneDescriptorDTO;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.ZoneOffset;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

class TimezoneServiceTest {

	private TimezoneService timezoneService;

	@BeforeEach
	void setUp() {
		timezoneService = new TimezoneService();
	}

	@AfterEach
	void tearDown() {
		TimezoneContext.clear();
	}

	@Test
	@DisplayName("toUserTime accurately converts UTC LocalDateTime to user zone")
	void testToUserTime() {
		ZoneId jakarta = ZoneId.of("Asia/Jakarta"); // UTC+7
		TimezoneContext.setZoneId(jakarta);

		LocalDateTime utcTime = LocalDateTime.of(2026, 10, 24, 13, 0, 0);
		LocalDateTime localTime = timezoneService.toUserTime(utcTime);

		assertEquals(LocalDateTime.of(2026, 10, 24, 20, 0, 0), localTime);
	}

	@Test
	@DisplayName("toUtc accurately converts user local LocalDateTime to UTC")
	void testToUtc() {
		ZoneId newYork = ZoneId.of("America/New_York"); // UTC-4 (EDT in Oct)
		TimezoneContext.setZoneId(newYork);

		LocalDateTime localTime = LocalDateTime.of(2026, 10, 24, 10, 0, 0);
		LocalDateTime utcTime = timezoneService.toUtc(localTime);

		assertEquals(LocalDateTime.of(2026, 10, 24, 14, 0, 0), utcTime);
	}

	@Test
	@DisplayName("getStartOfDayUtc computes exact UTC cutoff for local midnight")
	void testGetStartOfDayUtc() {
		ZoneId jakarta = ZoneId.of("Asia/Jakarta"); // UTC+7
		LocalDate date = LocalDate.of(2026, 10, 25);

		// Midnight in Jakarta on Oct 25 is Oct 24 17:00:00 UTC
		LocalDateTime startUtc = timezoneService.getStartOfDayUtc(date, jakarta);
		assertEquals(LocalDateTime.of(2026, 10, 24, 17, 0, 0), startUtc);
	}

	@Test
	@DisplayName("getStartOfMonthUtc computes UTC timestamp for start of month")
	void testGetStartOfMonthUtc() {
		ZoneId tokyo = ZoneId.of("Asia/Tokyo"); // UTC+9
		LocalDateTime startOfMonth = timezoneService.getStartOfMonthUtc(2026, 11, tokyo);

		// Nov 1 00:00:00 Tokyo is Oct 31 15:00:00 UTC
		assertEquals(LocalDateTime.of(2026, 10, 31, 15, 0, 0), startOfMonth);
	}

	@Test
	@DisplayName("getAvailableTimezones returns curated list including Indonesian and global zones")
	void testGetAvailableTimezones() {
		List<TimezoneDescriptorDTO> list = timezoneService.getAvailableTimezones();
		assertNotNull(list);
		assertFalse(list.isEmpty());

		boolean hasJakarta = list.stream().anyMatch(t -> "Asia/Jakarta".equals(t.getId()));
		boolean hasMakassar = list.stream().anyMatch(t -> "Asia/Makassar".equals(t.getId()));
		boolean hasUtc = list.stream().anyMatch(t -> "UTC".equals(t.getId()));
		boolean hasNewYork = list.stream().anyMatch(t -> "America/New_York".equals(t.getId()));

		assertTrue(hasJakarta, "Should contain Asia/Jakarta");
		assertTrue(hasMakassar, "Should contain Asia/Makassar");
		assertTrue(hasUtc, "Should contain UTC");
		assertTrue(hasNewYork, "Should contain America/New_York");
	}

	@Test
	@DisplayName("getCurrentTimezoneInfo returns non-null context with UTC and local timestamps")
	void testGetCurrentTimezoneInfo() {
		TimezoneContext.setZoneId(ZoneId.of("Asia/Jakarta"));
		CurrentTimezoneInfoDTO info = timezoneService.getCurrentTimezoneInfo();

		assertNotNull(info);
		assertEquals("Asia/Jakarta", info.getZoneId());
		assertNotNull(info.getUtcTime());
		assertNotNull(info.getLocalTime());
		assertEquals("+07:00", info.getOffset());
	}
}
