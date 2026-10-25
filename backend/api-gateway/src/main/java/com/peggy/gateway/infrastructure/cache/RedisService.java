package com.peggy.gateway.infrastructure.cache;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.stereotype.Service;

import java.util.concurrent.TimeUnit;

/**
 * High-performance Redis utility for the API Gateway:
 * - Distributed Rate Limiting (Token / Sliding Window)
 * - Token Blacklisting & Session Revocation
 * - Idempotency & Distributed Locks
 * - Response & Claims Caching
 * Fail-safe: Gracefully falls back if Redis is temporarily unreachable.
 */
@Service
public class RedisService {

	private static final Logger log = LoggerFactory.getLogger(RedisService.class);

	private final RedisTemplate<String, Object> redisTemplate;

	public RedisService(RedisTemplate<String, Object> redisTemplate) {
		this.redisTemplate = redisTemplate;
	}

	public void set(String key, Object value) {
		try {
			redisTemplate.opsForValue().set(key, value);
		} catch (Exception e) {
			log.warn("Redis set failed for key '{}': {}", key, e.getMessage());
		}
	}

	public void setWithTtl(String key, Object value, long timeout, TimeUnit unit) {
		try {
			redisTemplate.opsForValue().set(key, value, timeout, unit);
		} catch (Exception e) {
			log.warn("Redis setWithTtl failed for key '{}': {}", key, e.getMessage());
		}
	}

	public Object get(String key) {
		try {
			return redisTemplate.opsForValue().get(key);
		} catch (Exception e) {
			log.warn("Redis get failed for key '{}': {}", key, e.getMessage());
			return null;
		}
	}

	public void delete(String key) {
		try {
			redisTemplate.delete(key);
		} catch (Exception e) {
			log.warn("Redis delete failed for key '{}': {}", key, e.getMessage());
		}
	}

	public void expire(String key, long timeout, TimeUnit unit) {
		try {
			redisTemplate.expire(key, timeout, unit);
		} catch (Exception e) {
			log.warn("Redis expire failed for key '{}': {}", key, e.getMessage());
		}
	}

	public boolean exists(String key) {
		try {
			return Boolean.TRUE.equals(redisTemplate.hasKey(key));
		} catch (Exception e) {
			log.warn("Redis exists check failed for key '{}': {}", key, e.getMessage());
			return false;
		}
	}

	public boolean setIfAbsent(String key, Object value, long timeout, TimeUnit unit) {
		try {
			return Boolean.TRUE.equals(redisTemplate.opsForValue().setIfAbsent(key, value, timeout, unit));
		} catch (Exception e) {
			log.warn("Redis setIfAbsent failed for key '{}': {}", key, e.getMessage());
			return false;
		}
	}

	public Long increment(String key, long delta) {
		try {
			return redisTemplate.opsForValue().increment(key, delta);
		} catch (Exception e) {
			log.warn("Redis increment failed for key '{}': {}", key, e.getMessage());
			return null;
		}
	}

	/**
	 * Rate limiter using atomic counter with window expiry.
	 *
	 * @param key           Redis tracking key (e.g. RATE_LIMIT:USER:123)
	 * @param maxRequests   Maximum requests allowed within the window
	 * @param windowSeconds Window length in seconds
	 * @return RateLimitResult with limit, remaining, and reset seconds
	 */
	public RateLimitResult checkRateLimit(String key, long maxRequests, long windowSeconds) {
		try {
			Long count = redisTemplate.opsForValue().increment(key);
			if (count == null) {
				return RateLimitResult.allowed(1, maxRequests, windowSeconds);
			}

			if (count == 1) {
				redisTemplate.expire(key, windowSeconds, TimeUnit.SECONDS);
			}

			Long ttl = redisTemplate.getExpire(key, TimeUnit.SECONDS);
			long resetSeconds = (ttl != null && ttl > 0) ? ttl : windowSeconds;

			if (count > maxRequests) {
				return RateLimitResult.blocked(count, maxRequests, resetSeconds);
			}

			return RateLimitResult.allowed(count, maxRequests, resetSeconds);
		} catch (Exception e) {
			log.warn("Redis rate limit check failed for key '{}' (failing open): {}", key, e.getMessage());
			// Fail open on Redis connectivity issue so service isn't unavailable
			return RateLimitResult.allowed(1, maxRequests, windowSeconds);
		}
	}

	/**
	 * Blacklists a JWT token until its natural expiration.
	 */
	public void blacklistToken(String token, long expireSeconds) {
		if (token == null || expireSeconds <= 0) return;
		String key = String.format(RedisKeyConstants.TOKEN_BLACKLIST, token);
		setWithTtl(key, "revoked", expireSeconds, TimeUnit.SECONDS);
	}

	/**
	 * Checks if a token has been blacklisted (e.g. after logout or revocation).
	 */
	public boolean isTokenBlacklisted(String token) {
		if (token == null) return false;
		String key = String.format(RedisKeyConstants.TOKEN_BLACKLIST, token);
		return exists(key);
	}

	/**
	 * Revoke all sessions for a user ID.
	 */
	public void revokeUser(Long userId, long expireSeconds) {
		if (userId == null) return;
		String key = String.format(RedisKeyConstants.REVOKED_USER, userId);
		setWithTtl(key, "revoked", expireSeconds, TimeUnit.SECONDS);
	}

	/**
	 * Check if user's sessions have been revoked.
	 */
	public boolean isUserRevoked(Long userId) {
		if (userId == null) return false;
		String key = String.format(RedisKeyConstants.REVOKED_USER, userId);
		return exists(key);
	}

	public void hashPut(String key, String field, Object value) {
		try {
			redisTemplate.opsForHash().put(key, field, value);
		} catch (Exception e) {
			log.warn("Redis hashPut failed for key '{}': {}", key, e.getMessage());
		}
	}

	public Object hashGet(String key, String field) {
		try {
			return redisTemplate.opsForHash().get(key, field);
		} catch (Exception e) {
			log.warn("Redis hashGet failed for key '{}': {}", key, e.getMessage());
			return null;
		}
	}

	public java.util.Map<Object, Object> hashGetAll(String key) {
		try {
			return redisTemplate.opsForHash().entries(key);
		} catch (Exception e) {
			log.warn("Redis hashGetAll failed for key '{}': {}", key, e.getMessage());
			return java.util.Map.of();
		}
	}

	public void hashDelete(String key, String field) {
		try {
			redisTemplate.opsForHash().delete(key, field);
		} catch (Exception e) {
			log.warn("Redis hashDelete failed for key '{}': {}", key, e.getMessage());
		}
	}

	/**
	 * Revoke every token issued to a device up to {@code revokedAtMillis}.
	 * Tokens issued after that instant (fresh login) remain valid.
	 */
	public void revokeDevice(Long userId, String deviceId, long revokedAtMillis, long expireSeconds) {
		if (userId == null || deviceId == null) return;
		String key = String.format(RedisKeyConstants.REVOKED_DEVICE, userId, deviceId);
		setWithTtl(key, revokedAtMillis, expireSeconds, TimeUnit.SECONDS);
	}

	/**
	 * @return epoch millis at which the device was revoked, or null if not revoked.
	 */
	public Long getDeviceRevokedAt(Long userId, String deviceId) {
		if (userId == null || deviceId == null) return null;
		Object v = get(String.format(RedisKeyConstants.REVOKED_DEVICE, userId, deviceId));
		return v instanceof Number n ? n.longValue() : null;
	}
}
