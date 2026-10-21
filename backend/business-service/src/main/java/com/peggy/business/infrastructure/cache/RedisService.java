package com.peggy.business.infrastructure.cache;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.stereotype.Service;

import java.util.Objects;
import java.util.concurrent.TimeUnit;

/**
 * Enterprise Redis service for business-service:
 * - Distributed Locks & Idempotency guards (SETNX + TTL)
 * - Cache-aside for Pockets, Transactions & Exchange Rates
 * - Cache eviction triggers on mutations
 * - Resilient fail-open behavior on network interruptions.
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

	@SuppressWarnings("unchecked")
	public <T> T get(String key, Class<T> clazz) {
		try {
			Object val = redisTemplate.opsForValue().get(key);
			if (val != null && clazz.isInstance(val)) {
				return (T) val;
			}
			return null;
		} catch (Exception e) {
			log.warn("Redis typed get failed for key '{}': {}", key, e.getMessage());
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
			log.warn("Redis exists failed for key '{}': {}", key, e.getMessage());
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
	 * Distributed lock acquisition using atomic SETNX + TTL.
	 *
	 * @param lockKey       Unique lock resource key
	 * @param lockValue     Owner token (e.g. UUID)
	 * @param expireSeconds Lock auto-release TTL
	 * @return true if lock acquired successfully
	 */
	public boolean acquireLock(String lockKey, String lockValue, long expireSeconds) {
		try {
			return Boolean.TRUE.equals(
					redisTemplate.opsForValue().setIfAbsent(lockKey, lockValue, expireSeconds, TimeUnit.SECONDS));
		} catch (Exception e) {
			log.warn("Failed to acquire distributed lock for '{}': {}", lockKey, e.getMessage());
			// If Redis is unreachable, fail-open to avoid blocking core operations
			return true;
		}
	}

	/**
	 * Safely releases lock only if owned by the caller.
	 */
	public boolean releaseLock(String lockKey, String lockValue) {
		try {
			Object current = redisTemplate.opsForValue().get(lockKey);
			if (Objects.equals(current, lockValue)) {
				return Boolean.TRUE.equals(redisTemplate.delete(lockKey));
			}
			return false;
		} catch (Exception e) {
			log.warn("Failed to release distributed lock for '{}': {}", lockKey, e.getMessage());
			return false;
		}
	}

	/**
	 * Evicts user pocket caches on mutations (transaction create, pocket update).
	 */
	public void evictUserPocketsCache(Long userId) {
		if (userId == null) return;
		delete(String.format(RedisKeyConstants.USER_POCKETS_CACHE, userId));
		delete(String.format(RedisKeyConstants.DASHBOARD_AGGREGATION, userId));
	}
}
