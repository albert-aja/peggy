package com.peggy.shared.constants;

/**
 * Cross-service constants (header names, default values, etc.).
 */
public final class AppConstants {

	private AppConstants() {
	}

	public static final String HEADER_AUTH_TOKEN = "Authorization";
	public static final String HEADER_USER_ID = "X-User-Id";
	public static final String DEFAULT_PAGE_NUMBER = "1";
	public static final String DEFAULT_PAGE_SIZE = "20";
}
