package com.peggy.business.common.timezone;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.extern.slf4j.Slf4j;
import org.springframework.core.Ordered;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.time.ZoneId;
import java.time.ZoneOffset;
import java.util.Map;

/**
 * Filter that extracts client timezone preference from HTTP headers
 * ({@code X-Timezone} or {@code Time-Zone}) and sets it into {@link TimezoneContext}.
 */
@Slf4j
@Component
@Order(Ordered.HIGHEST_PRECEDENCE + 50)
public class TimezoneFilter extends OncePerRequestFilter {

	public static final String HEADER_X_TIMEZONE = "X-Timezone";
	public static final String HEADER_TIME_ZONE = "Time-Zone";

	// Common regional aliases mapped to canonical IANA timezone IDs
	private static final Map<String, String> TIMEZONE_ALIASES = Map.ofEntries(
			Map.entry("WIB", "Asia/Jakarta"),
			Map.entry("WITA", "Asia/Makassar"),
			Map.entry("WIT", "Asia/Jayapura"),
			Map.entry("SGT", "Asia/Singapore"),
			Map.entry("JST", "Asia/Tokyo"),
			Map.entry("EST", "America/New_York"),
			Map.entry("EDT", "America/New_York"),
			Map.entry("CST", "America/Chicago"),
			Map.entry("CDT", "America/Chicago"),
			Map.entry("PST", "America/Los_Angeles"),
			Map.entry("PDT", "America/Los_Angeles")
	);

	@Override
	protected void doFilterInternal(HttpServletRequest request,
	                                HttpServletResponse response,
	                                FilterChain filterChain) throws ServletException, IOException {
		String tzHeader = request.getHeader(HEADER_X_TIMEZONE);
		if (tzHeader == null || tzHeader.isBlank()) {
			tzHeader = request.getHeader(HEADER_TIME_ZONE);
		}

		ZoneId resolvedZone = resolveZoneId(tzHeader);
		TimezoneContext.setZoneId(resolvedZone);

		// Echo resolved timezone back in response header for observability
		response.setHeader(HEADER_X_TIMEZONE, resolvedZone.getId());

		try {
			filterChain.doFilter(request, response);
		} finally {
			TimezoneContext.clear();
		}
	}

	public static ZoneId resolveZoneId(String headerValue) {
		if (headerValue == null || headerValue.isBlank()) {
			return TimezoneContext.DEFAULT_ZONE;
		}

		String clean = headerValue.trim();

		// Check aliases
		String uppercase = clean.toUpperCase();
		if (TIMEZONE_ALIASES.containsKey(uppercase)) {
			clean = TIMEZONE_ALIASES.get(uppercase);
		}

		// Handle raw offsets like +07:00, -04:00, +0700
		try {
			return ZoneId.of(clean);
		} catch (Exception e) {
			// Try GMT/UTC prefix if offset syntax
			if (clean.startsWith("+") || clean.startsWith("-")) {
				try {
					return ZoneId.of("GMT" + clean);
				} catch (Exception ignored) {
				}
			}
			log.warn("Invalid timezone '{}' supplied in request header, falling back to UTC", headerValue);
			return TimezoneContext.DEFAULT_ZONE;
		}
	}
}
