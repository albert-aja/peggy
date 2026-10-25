package com.peggy.business.infrastructure.cache.admin;

import com.peggy.business.infrastructure.cache.admin.dto.AdminRedisRequests.ResetRateLimitRequest;
import com.peggy.business.infrastructure.cache.admin.dto.RedisKeyDetailDTO;
import com.peggy.business.infrastructure.cache.admin.service.RedisAdminService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.redis.connection.DataType;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.data.redis.core.ValueOperations;

import java.util.List;
import java.util.concurrent.TimeUnit;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class RedisAdminServiceTest {

	@Mock
	private RedisTemplate<String, Object> redisTemplate;

	@Mock
	private ValueOperations<String, Object> valueOps;

	private RedisAdminService service;

	@BeforeEach
	void setUp() {
		lenient().when(redisTemplate.opsForValue()).thenReturn(valueOps);
		service = new RedisAdminService(redisTemplate);
	}

	@Test
	@DisplayName("categorizeKey classifies keys correctly")
	void testCategorizeKey() {
		assertThat(RedisAdminService.categorizeKey("CACHE:POCKET:10")).isEqualTo("Pockets Cache");
		assertThat(RedisAdminService.categorizeKey("CACHE:USER_POCKETS:10")).isEqualTo("Pockets Cache");
		assertThat(RedisAdminService.categorizeKey("CACHE:TRANSACTION:101")).isEqualTo("Transactions Cache");
		assertThat(RedisAdminService.categorizeKey("CACHE:DASHBOARD:42")).isEqualTo("Dashboard Aggregates");
		assertThat(RedisAdminService.categorizeKey("CACHE:RATES:USD")).isEqualTo("Exchange Rates");
		assertThat(RedisAdminService.categorizeKey("CACHE:COMMODITY:GOLD:IDR")).isEqualTo("Commodity Prices");
		assertThat(RedisAdminService.categorizeKey("RATE_LIMIT:USER:55")).isEqualTo("Rate Limit (User)");
		assertThat(RedisAdminService.categorizeKey("RATE_LIMIT:IP:127.0.0.1")).isEqualTo("Rate Limit (IP)");
		assertThat(RedisAdminService.categorizeKey("IDEMPOTENCY:TX:1:abc")).isEqualTo("Idempotency & Locks");
		assertThat(RedisAdminService.categorizeKey("IDEMPOTENCY:LOCK:1:abc")).isEqualTo("Idempotency & Locks");
		assertThat(RedisAdminService.categorizeKey("BLACKLIST:TOKEN:jwt.token.here")).isEqualTo("Token Blacklist");
		assertThat(RedisAdminService.categorizeKey("UNKNOWN_PREFIX:FOO")).isEqualTo("Other");
	}

	@Test
	@DisplayName("deleteKey calls redisTemplate.delete")
	void testDeleteKey() {
		when(redisTemplate.delete("CACHE:FOO")).thenReturn(true);
		boolean result = service.deleteKey("CACHE:FOO");
		assertThat(result).isTrue();
		verify(redisTemplate).delete("CACHE:FOO");
	}

	@Test
	@DisplayName("deleteBatch calls redisTemplate.delete with collection")
	void testDeleteBatch() {
		List<String> keys = List.of("k1", "k2");
		when(redisTemplate.delete(keys)).thenReturn(2L);
		long count = service.deleteBatch(keys);
		assertThat(count).isEqualTo(2L);
	}

	@Test
	@DisplayName("updateTtl persists or sets expiry")
	void testUpdateTtl() {
		when(redisTemplate.persist("k1")).thenReturn(true);
		assertThat(service.updateTtl("k1", -1L)).isTrue();

		when(redisTemplate.expire(eq("k2"), eq(60L), eq(TimeUnit.SECONDS))).thenReturn(true);
		assertThat(service.updateTtl("k2", 60L)).isTrue();
	}

	@Test
	@DisplayName("resetRateLimit deletes user rate limit key when identifier given")
	void testResetRateLimitSpecificUser() {
		when(redisTemplate.delete("RATE_LIMIT:USER:123")).thenReturn(true);

		ResetRateLimitRequest req = ResetRateLimitRequest.builder()
				.targetType("USER")
				.identifier("123")
				.build();

		long count = service.resetRateLimit(req);
		assertThat(count).isEqualTo(1L);
		verify(redisTemplate).delete("RATE_LIMIT:USER:123");
	}

	@Test
	@DisplayName("getKeyDetail returns detail for string key")
	void testGetKeyDetailString() {
		when(redisTemplate.type("TEST:KEY")).thenReturn(DataType.STRING);
		when(redisTemplate.getExpire("TEST:KEY", TimeUnit.SECONDS)).thenReturn(300L);
		when(valueOps.get("TEST:KEY")).thenReturn("{\"status\":\"active\"}");
		when(valueOps.size("TEST:KEY")).thenReturn(19L);

		RedisKeyDetailDTO detail = service.getKeyDetail("TEST:KEY");

		assertThat(detail.getKey()).isEqualTo("TEST:KEY");
		assertThat(detail.getType()).isEqualTo("string");
		assertThat(detail.getTtlSeconds()).isEqualTo(300L);
		assertThat(detail.getValueString()).contains("status");
	}
}
