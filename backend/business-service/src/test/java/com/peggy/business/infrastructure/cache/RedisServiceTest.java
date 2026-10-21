package com.peggy.business.infrastructure.cache;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.data.redis.core.ValueOperations;

import java.util.concurrent.TimeUnit;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class RedisServiceTest {

	@Mock
	private RedisTemplate<String, Object> redisTemplate;

	@Mock
	private ValueOperations<String, Object> valueOps;

	private RedisService redisService;

	@BeforeEach
	void setUp() {
		lenient().when(redisTemplate.opsForValue()).thenReturn(valueOps);
		redisService = new RedisService(redisTemplate);
	}

	@Test
	@DisplayName("acquireLock invokes setIfAbsent with lock token and TTL")
	void testAcquireLock() {
		String lockKey = "IDEMPOTENCY:LOCK:1:tx-123";
		String token = "uuid-token";
		when(valueOps.setIfAbsent(eq(lockKey), eq(token), eq(10L), eq(TimeUnit.SECONDS)))
				.thenReturn(true);

		boolean acquired = redisService.acquireLock(lockKey, token, 10);
		assertThat(acquired).isTrue();
	}

	@Test
	@DisplayName("releaseLock deletes key only if current owner matches token")
	void testReleaseLockOwnerMatches() {
		String lockKey = "IDEMPOTENCY:LOCK:1:tx-123";
		String token = "uuid-token";
		when(valueOps.get(lockKey)).thenReturn(token);
		when(redisTemplate.delete(lockKey)).thenReturn(true);

		boolean released = redisService.releaseLock(lockKey, token);
		assertThat(released).isTrue();
		verify(redisTemplate).delete(lockKey);
	}

	@Test
	@DisplayName("releaseLock refuses to delete if lock is owned by someone else")
	void testReleaseLockOwnerDiffers() {
		String lockKey = "IDEMPOTENCY:LOCK:1:tx-123";
		when(valueOps.get(lockKey)).thenReturn("different-owner");

		boolean released = redisService.releaseLock(lockKey, "my-token");
		assertThat(released).isFalse();
		verify(redisTemplate, never()).delete(lockKey);
	}

	@Test
	@DisplayName("evictUserPocketsCache deletes user pocket and dashboard caches")
	void testEvictUserPocketsCache() {
		Long userId = 42L;
		redisService.evictUserPocketsCache(userId);

		verify(redisTemplate).delete(String.format(RedisKeyConstants.USER_POCKETS_CACHE, userId));
		verify(redisTemplate).delete(String.format(RedisKeyConstants.DASHBOARD_AGGREGATION, userId));
	}
}
