package com.peggy.business.config;

import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.time.LocalDateTime;

import static org.junit.jupiter.api.Assertions.*;

class JacksonTimezoneTest {

	private ObjectMapper objectMapper;

	@Data
	@NoArgsConstructor
	@AllArgsConstructor
	static class SampleTimePayload {
		private String title;
		private LocalDateTime eventTime;
	}

	@BeforeEach
	void setUp() {
		JacksonConfig config = new JacksonConfig();
		objectMapper = config.objectMapper();
	}

	@Test
	@DisplayName("Deserializes standard ISO-8601 UTC string with 'Z'")
	void testDeserializeUtcWithZ() throws Exception {
		String json = "{\"title\":\"Grocery\",\"eventTime\":\"2026-10-24T13:58:35Z\"}";
		SampleTimePayload payload = objectMapper.readValue(json, SampleTimePayload.class);

		assertNotNull(payload);
		assertEquals("Grocery", payload.getTitle());
		assertEquals(LocalDateTime.of(2026, 10, 24, 13, 58, 35), payload.getEventTime());
	}

	@Test
	@DisplayName("Deserializes ISO-8601 with positive offset (+07:00) and converts to UTC")
	void testDeserializeWithPositiveOffset() throws Exception {
		// 20:58:35 at +07:00 is 13:58:35 UTC
		String json = "{\"title\":\"Dinner\",\"eventTime\":\"2026-10-24T20:58:35+07:00\"}";
		SampleTimePayload payload = objectMapper.readValue(json, SampleTimePayload.class);

		assertNotNull(payload);
		assertEquals(LocalDateTime.of(2026, 10, 24, 13, 58, 35), payload.getEventTime());
	}

	@Test
	@DisplayName("Deserializes ISO-8601 with negative offset (-04:00) and converts to UTC")
	void testDeserializeWithNegativeOffset() throws Exception {
		// 09:58:35 at -04:00 is 13:58:35 UTC
		String json = "{\"title\":\"Breakfast\",\"eventTime\":\"2026-10-24T09:58:35-04:00\"}";
		SampleTimePayload payload = objectMapper.readValue(json, SampleTimePayload.class);

		assertNotNull(payload);
		assertEquals(LocalDateTime.of(2026, 10, 24, 13, 58, 35), payload.getEventTime());
	}

	@Test
	@DisplayName("Deserializes naive local ISO string")
	void testDeserializeNaiveIso() throws Exception {
		String json = "{\"title\":\"Coffee\",\"eventTime\":\"2026-10-24T13:58:35\"}";
		SampleTimePayload payload = objectMapper.readValue(json, SampleTimePayload.class);

		assertNotNull(payload);
		assertEquals(LocalDateTime.of(2026, 10, 24, 13, 58, 35), payload.getEventTime());
	}

	@Test
	@DisplayName("Deserializes space-separated date time string")
	void testDeserializeSpaceSeparated() throws Exception {
		String json = "{\"title\":\"Taxi\",\"eventTime\":\"2026-10-24 13:58:35\"}";
		SampleTimePayload payload = objectMapper.readValue(json, SampleTimePayload.class);

		assertNotNull(payload);
		assertEquals(LocalDateTime.of(2026, 10, 24, 13, 58, 35), payload.getEventTime());
	}

	@Test
	@DisplayName("Deserializes numeric epoch timestamp (millis)")
	void testDeserializeEpochMillis() throws Exception {
		// 1729778315000L = 2024-10-24T13:58:35 UTC
		long epochMillis = 1729778315000L;
		String json = "{\"title\":\"Subscription\",\"eventTime\":\"" + epochMillis + "\"}";
		SampleTimePayload payload = objectMapper.readValue(json, SampleTimePayload.class);

		assertNotNull(payload);
		assertEquals(LocalDateTime.of(2024, 10, 24, 13, 58, 35), payload.getEventTime());
	}

	@Test
	@DisplayName("Serializes LocalDateTime to canonical ISO-8601 UTC string ending in 'Z'")
	void testSerializeUtcWithZ() throws Exception {
		SampleTimePayload payload = new SampleTimePayload("Savings", LocalDateTime.of(2026, 10, 24, 13, 58, 35));
		String json = objectMapper.writeValueAsString(payload);

		assertTrue(json.contains("\"eventTime\":\"2026-10-24T13:58:35Z\""));
	}
}
