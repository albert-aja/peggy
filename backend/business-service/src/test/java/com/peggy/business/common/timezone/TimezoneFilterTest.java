package com.peggy.business.common.timezone;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockFilterChain;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;

import java.time.ZoneId;

import static org.junit.jupiter.api.Assertions.*;

class TimezoneFilterTest {

	private final TimezoneFilter filter = new TimezoneFilter();

	@AfterEach
	void tearDown() {
		TimezoneContext.clear();
	}

	@Test
	@DisplayName("resolveZoneId resolves standard IANA timezones")
	void testStandardIanaZone() {
		ZoneId zone = TimezoneFilter.resolveZoneId("Asia/Jakarta");
		assertEquals("Asia/Jakarta", zone.getId());
	}

	@Test
	@DisplayName("resolveZoneId resolves Indonesian regional aliases (WIB, WITA, WIT)")
	void testIndonesianAliases() {
		assertEquals("Asia/Jakarta", TimezoneFilter.resolveZoneId("WIB").getId());
		assertEquals("Asia/Makassar", TimezoneFilter.resolveZoneId("WITA").getId());
		assertEquals("Asia/Jayapura", TimezoneFilter.resolveZoneId("WIT").getId());
	}

	@Test
	@DisplayName("resolveZoneId resolves US and international aliases (EST, PST, SGT, JST)")
	void testInternationalAliases() {
		assertEquals("America/New_York", TimezoneFilter.resolveZoneId("EST").getId());
		assertEquals("America/Los_Angeles", TimezoneFilter.resolveZoneId("PST").getId());
		assertEquals("Asia/Singapore", TimezoneFilter.resolveZoneId("SGT").getId());
		assertEquals("Asia/Tokyo", TimezoneFilter.resolveZoneId("JST").getId());
	}

	@Test
	@DisplayName("resolveZoneId resolves raw offset syntax (+07:00, -05:00)")
	void testOffsetSyntax() {
		ZoneId zonePlus = TimezoneFilter.resolveZoneId("+07:00");
		assertNotNull(zonePlus);
		assertEquals("+07:00", zonePlus.getId());

		ZoneId zoneMinus = TimezoneFilter.resolveZoneId("-05:00");
		assertNotNull(zoneMinus);
		assertEquals("-05:00", zoneMinus.getId());
	}

	@Test
	@DisplayName("resolveZoneId falls back to UTC on invalid or null input")
	void testFallbackToUtc() {
		assertEquals(TimezoneContext.DEFAULT_ZONE, TimezoneFilter.resolveZoneId(null));
		assertEquals(TimezoneContext.DEFAULT_ZONE, TimezoneFilter.resolveZoneId(""));
		assertEquals(TimezoneContext.DEFAULT_ZONE, TimezoneFilter.resolveZoneId("Invalid/NonExistent_Zone"));
	}

	@Test
	@DisplayName("TimezoneFilter extracts X-Timezone header and echoes in response")
	void testFilterExecution() throws Exception {
		MockHttpServletRequest request = new MockHttpServletRequest();
		request.addHeader("X-Timezone", "Asia/Jakarta");
		MockHttpServletResponse response = new MockHttpServletResponse();
		MockFilterChain chain = new MockFilterChain();

		filter.doFilter(request, response, chain);

		assertEquals("Asia/Jakarta", response.getHeader("X-Timezone"));
		// Context should be cleared after filter completion
		assertEquals(TimezoneContext.DEFAULT_ZONE, TimezoneContext.getZoneId());
	}
}
