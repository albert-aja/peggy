package com.peggy.business.config;

import com.fasterxml.jackson.core.JsonGenerator;
import com.fasterxml.jackson.databind.JsonSerializer;
import com.fasterxml.jackson.databind.SerializerProvider;

import java.io.IOException;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

/**
 * Standard serializer for {@link LocalDateTime} ensuring canonical ISO-8601 UTC output
 * ending with 'Z' so mobile, web, and external consumers never have ambiguity.
 */
public class TimezoneAwareLocalDateTimeSerializer extends JsonSerializer<LocalDateTime> {

	private static final DateTimeFormatter UTC_FORMATTER = DateTimeFormatter.ofPattern("yyyy-MM-dd'T'HH:mm:ss'Z'");

	@Override
	public void serialize(LocalDateTime value, JsonGenerator gen, SerializerProvider serializers) throws IOException {
		if (value == null) {
			gen.writeNull();
		} else {
			gen.writeString(value.format(UTC_FORMATTER));
		}
	}
}
