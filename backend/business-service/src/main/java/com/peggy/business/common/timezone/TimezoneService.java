package com.peggy.business.common.timezone;

import com.peggy.business.common.timezone.dto.CurrentTimezoneInfoDTO;
import com.peggy.business.common.timezone.dto.TimezoneDescriptorDTO;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.time.*;
import java.time.format.TextStyle;
import java.util.*;
import java.util.stream.Collectors;

/**
 * Service providing enterprise-grade timezone calculations, date range partitions,
 * and canonical conversions between UTC and user localized representations.
 */
@Slf4j
@Service
public class TimezoneService {

	// Curated list of major financial and user timezones
	private static final List<String> POPULAR_TIMEZONES = List.of(
			"Asia/Jakarta",
			"Asia/Makassar",
			"Asia/Jayapura",
			"Asia/Singapore",
			"Asia/Kuala_Lumpur",
			"Asia/Bangkok",
			"Asia/Tokyo",
			"Asia/Hong_Kong",
			"UTC",
			"Europe/London",
			"Europe/Paris",
			"Europe/Berlin",
			"America/New_York",
			"America/Chicago",
			"America/Denver",
			"America/Los_Angeles",
			"Australia/Sydney"
	);

	/**
	 * Returns current request's ZoneId from thread-local context or UTC default.
	 */
	public ZoneId getCurrentZone() {
		return TimezoneContext.getZoneId();
	}

	/**
	 * Converts a UTC LocalDateTime to the user's localized LocalDateTime.
	 */
	public LocalDateTime toUserTime(LocalDateTime utcDateTime) {
		return toUserTime(utcDateTime, getCurrentZone());
	}

	/**
	 * Converts a UTC LocalDateTime to the specified zone's LocalDateTime.
	 */
	public LocalDateTime toUserTime(LocalDateTime utcDateTime, ZoneId zoneId) {
		if (utcDateTime == null) return null;
		ZoneId targetZone = (zoneId != null) ? zoneId : TimezoneContext.DEFAULT_ZONE;
		return utcDateTime.atZone(ZoneOffset.UTC).withZoneSameInstant(targetZone).toLocalDateTime();
	}

	/**
	 * Converts a user's localized LocalDateTime to UTC LocalDateTime.
	 */
	public LocalDateTime toUtc(LocalDateTime userDateTime) {
		return toUtc(userDateTime, getCurrentZone());
	}

	/**
	 * Converts a LocalDateTime in the given zone to UTC LocalDateTime.
	 */
	public LocalDateTime toUtc(LocalDateTime userDateTime, ZoneId zoneId) {
		if (userDateTime == null) return null;
		ZoneId sourceZone = (zoneId != null) ? zoneId : TimezoneContext.DEFAULT_ZONE;
		return userDateTime.atZone(sourceZone).withZoneSameInstant(ZoneOffset.UTC).toLocalDateTime();
	}

	/**
	 * Returns the current date in the user's timezone.
	 */
	public LocalDate getUserToday() {
		return getUserToday(getCurrentZone());
	}

	/**
	 * Returns the current date in the specified timezone.
	 */
	public LocalDate getUserToday(ZoneId zoneId) {
		ZoneId targetZone = (zoneId != null) ? zoneId : TimezoneContext.DEFAULT_ZONE;
		return LocalDate.now(targetZone);
	}

	/**
	 * Computes the UTC start-of-day for a given local date in the target timezone.
	 */
	public LocalDateTime getStartOfDayUtc(LocalDate date, ZoneId zoneId) {
		if (date == null) date = getUserToday(zoneId);
		ZoneId targetZone = (zoneId != null) ? zoneId : TimezoneContext.DEFAULT_ZONE;
		return date.atStartOfDay(targetZone).withZoneSameInstant(ZoneOffset.UTC).toLocalDateTime();
	}

	/**
	 * Computes the UTC end-of-day (23:59:59.999999999) for a given local date in the target timezone.
	 */
	public LocalDateTime getEndOfDayUtc(LocalDate date, ZoneId zoneId) {
		if (date == null) date = getUserToday(zoneId);
		ZoneId targetZone = (zoneId != null) ? zoneId : TimezoneContext.DEFAULT_ZONE;
		return date.atTime(LocalTime.MAX).atZone(targetZone).withZoneSameInstant(ZoneOffset.UTC).toLocalDateTime();
	}

	/**
	 * Computes the UTC start-of-month for a given year & month in the user's timezone.
	 */
	public LocalDateTime getStartOfMonthUtc(int year, int month, ZoneId zoneId) {
		LocalDate firstDay = LocalDate.of(year, month, 1);
		return getStartOfDayUtc(firstDay, zoneId);
	}

	/**
	 * Computes the UTC end-of-month for a given year & month in the user's timezone.
	 */
	public LocalDateTime getEndOfMonthUtc(int year, int month, ZoneId zoneId) {
		YearMonth ym = YearMonth.of(year, month);
		LocalDate lastDay = ym.atEndOfMonth();
		return getEndOfDayUtc(lastDay, zoneId);
	}

	/**
	 * Returns the list of curated supported timezones with current offsets and names.
	 */
	public List<TimezoneDescriptorDTO> getAvailableTimezones() {
		Instant now = Instant.now();
		return POPULAR_TIMEZONES.stream().map(id -> {
			try {
				ZoneId zone = ZoneId.of(id);
				ZoneOffset offset = zone.getRules().getOffset(now);
				int minutes = offset.getTotalSeconds() / 60;
				String prefix = (minutes >= 0 ? "+" : "-");
				int absMinutes = Math.abs(minutes);
				String offsetStr = String.format("%s%02d:%02d", prefix, absMinutes / 60, absMinutes % 60);

				String region = id.contains("/") ? id.substring(0, id.indexOf('/')) : "Global";
				String displayName = id + " (" + offsetStr + ")";

				return TimezoneDescriptorDTO.builder()
						.id(id)
						.name(displayName)
						.region(region)
						.currentOffset(offsetStr)
						.rawOffsetMinutes(minutes)
						.build();
			} catch (Exception e) {
				return null;
			}
		}).filter(Objects::nonNull).collect(Collectors.toList());
	}

	/**
	 * Returns full current timezone context info.
	 */
	public CurrentTimezoneInfoDTO getCurrentTimezoneInfo() {
		ZoneId zone = getCurrentZone();
		Instant now = Instant.now();
		ZoneOffset offset = zone.getRules().getOffset(now);
		int minutes = offset.getTotalSeconds() / 60;
		String offsetStr = String.format("%s%02d:%02d", minutes >= 0 ? "+" : "-", Math.abs(minutes) / 60, Math.abs(minutes) % 60);

		LocalDateTime utcNow = LocalDateTime.ofInstant(now, ZoneOffset.UTC);
		LocalDateTime localNow = LocalDateTime.ofInstant(now, zone);

		return CurrentTimezoneInfoDTO.builder()
				.zoneId(zone.getId())
				.displayName(zone.getDisplayName(TextStyle.FULL, Locale.ENGLISH) + " (" + offsetStr + ")")
				.utcTime(utcNow)
				.localTime(localNow)
				.offset(offsetStr)
				.build();
	}
}
