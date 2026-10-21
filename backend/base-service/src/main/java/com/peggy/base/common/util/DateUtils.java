package com.peggy.base.common.util;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

/**
 * Placeholder date/time helpers shared across base-service features.
 */
public final class DateUtils {

	private static final DateTimeFormatter DEFAULT_FORMATTER = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");

	private DateUtils() {
	}

	public static String format(LocalDateTime dateTime) {
		return dateTime == null ? null : dateTime.format(DEFAULT_FORMATTER);
	}
}
