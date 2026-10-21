package com.peggy.gateway.infrastructure.cache;

public record RateLimitResult(
		boolean limited,
		long currentCount,
		long limit,
		long remaining,
		long resetSeconds
) {
	public static RateLimitResult allowed(long currentCount, long limit, long resetSeconds) {
		return new RateLimitResult(false, currentCount, limit, Math.max(0, limit - currentCount), resetSeconds);
	}

	public static RateLimitResult blocked(long currentCount, long limit, long resetSeconds) {
		return new RateLimitResult(true, currentCount, limit, 0, resetSeconds);
	}
}
