package com.peggy.business.common.timezone;

import java.time.ZoneId;
import java.time.ZoneOffset;

/**
 * Thread-local context holder for the current request's resolved timezone.
 * Defaults to UTC if no client or user timezone is specified.
 */
public final class TimezoneContext {

	private static final ThreadLocal<ZoneId> CURRENT_ZONE = new ThreadLocal<>();
	public static final ZoneId DEFAULT_ZONE = ZoneOffset.UTC;

	private TimezoneContext() {
	}

	public static void setZoneId(ZoneId zoneId) {
		CURRENT_ZONE.set(zoneId != null ? zoneId : DEFAULT_ZONE);
	}

	public static ZoneId getZoneId() {
		ZoneId zone = CURRENT_ZONE.get();
		return zone != null ? zone : DEFAULT_ZONE;
	}

	public static void clear() {
		CURRENT_ZONE.remove();
	}
}
