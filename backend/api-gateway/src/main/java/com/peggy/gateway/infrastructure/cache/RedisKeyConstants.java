package com.peggy.gateway.infrastructure.cache;

/**
 * Centralized Redis key naming for api-gateway.
 */
public final class RedisKeyConstants {

	private RedisKeyConstants() {
	}

	public static final String RATE_LIMIT_USER = "RATE_LIMIT:USER:%s";
	public static final String RATE_LIMIT_IP = "RATE_LIMIT:IP:%s";
	public static final String TOKEN_BLACKLIST = "AUTH:TOKEN:BLACKLIST:%s";
	public static final String TOKEN_VALIDATION_CACHE = "AUTH:TOKEN:VALID:%s";
	public static final String REVOKED_USER = "AUTH:USER:REVOKED:%s";
	public static final String USER_SESSIONS = "AUTH:USER:SESSIONS:%s";
	public static final String REVOKED_DEVICE = "AUTH:USER:REVOKED_DEVICE:%s:%s";
	public static final String GATEWAY_MAINTENANCE_MODE = "SYSTEM:GATEWAY:MAINTENANCE";
}
