package com.peggy.business.config;

import com.fasterxml.jackson.core.JsonParseException;
import com.fasterxml.jackson.core.JsonParser;
import com.fasterxml.jackson.databind.DeserializationContext;
import com.fasterxml.jackson.databind.JsonDeserializer;

import java.io.IOException;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.time.format.DateTimeParseException;

/**
 * Robust, timezone-aware deserializer for {@link LocalDateTime}.
 *
 * Seamlessly handles:
 * 1. ISO-8601 with UTC 'Z' indicator (e.g. "2026-10-24T13:58:35Z")
 * 2. ISO-8601 with explicit timezone offsets (e.g. "2026-10-24T20:58:35+07:00", "-04:00") -> normalized to UTC LocalDateTime
 * 3. Standard local ISO-8601 strings (e.g. "2026-10-24T13:58:35", "2026-10-24T13:58:35.123456")
 * 4. Space-delimited strings (e.g. "2026-10-24 13:58:35")
 * 5. Unix epoch milliseconds or seconds
 */
public class TimezoneAwareLocalDateTimeDeserializer extends JsonDeserializer<LocalDateTime> {

	private static final DateTimeFormatter SPACE_FORMATTER = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");

	@Override
	public LocalDateTime deserialize(JsonParser p, DeserializationContext ctxt) throws IOException {
		String text = p.getText();
		if (text == null || text.trim().isEmpty()) {
			return null;
		}
		text = text.trim();

		// 1. Try ISO Offset/UTC format (e.g., ends with 'Z' or contains '+', or '-' in time part)
		if (text.endsWith("Z") || text.endsWith("z") || text.contains("+")
				|| (text.length() > 10 && text.substring(10).contains("-"))) {
			try {
				OffsetDateTime odt = OffsetDateTime.parse(text);
				return odt.withOffsetSameInstant(ZoneOffset.UTC).toLocalDateTime();
			} catch (DateTimeParseException ignored) {
			}
		}

		// 2. Try Instant format
		try {
			Instant instant = Instant.parse(text);
			return LocalDateTime.ofInstant(instant, ZoneOffset.UTC);
		} catch (DateTimeParseException ignored) {
		}

		// 3. Try standard ISO_LOCAL_DATE_TIME
		try {
			return LocalDateTime.parse(text, DateTimeFormatter.ISO_LOCAL_DATE_TIME);
		} catch (DateTimeParseException ignored) {
		}

		// 4. Try space-delimited format "yyyy-MM-dd HH:mm:ss"
		try {
			return LocalDateTime.parse(text, SPACE_FORMATTER);
		} catch (DateTimeParseException ignored) {
		}

		// 5. Try numeric epoch timestamp
		try {
			long epoch = Long.parseLong(text);
			if (epoch > 100_000_000_000L) { // Epoch milliseconds
				return LocalDateTime.ofInstant(Instant.ofEpochMilli(epoch), ZoneOffset.UTC);
			} else { // Epoch seconds
				return LocalDateTime.ofInstant(Instant.ofEpochSecond(epoch), ZoneOffset.UTC);
			}
		} catch (NumberFormatException ignored) {
		}

		throw new JsonParseException(p, "Unable to parse timezone-aware LocalDateTime string: '" + text + "'");
	}
}
