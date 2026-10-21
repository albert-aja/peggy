package com.peggy.base.infrastructure.cache;

/**
 * Centralized Redis key naming for base-service.
 */
public final class RedisKeyConstants {

	private RedisKeyConstants() {
	}

	public static final String AUTH_TOKEN_BLACKLIST = "AUTH:TOKEN:BLACKLIST:%s";
	public static final String AUTH_SESSION = "AUTH:SESSION:%s";
	public static final String AUTH_OTP = "AUTH:OTP:%s";
	public static final String USER_PROFILE = "USER:PROFILE:%s";
}
