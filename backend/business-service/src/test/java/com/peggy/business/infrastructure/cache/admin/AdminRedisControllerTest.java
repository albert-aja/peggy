package com.peggy.business.infrastructure.cache.admin;

import com.peggy.business.infrastructure.cache.admin.controller.AdminRedisController;
import com.peggy.business.infrastructure.cache.admin.dto.AdminRedisRequests.*;
import com.peggy.business.infrastructure.cache.admin.dto.RedisKeyDetailDTO;
import com.peggy.business.infrastructure.cache.admin.dto.RedisKeySummaryDTO;
import com.peggy.business.infrastructure.cache.admin.dto.RedisServerOverviewDTO;
import com.peggy.business.infrastructure.cache.admin.service.RedisAdminService;
import com.peggy.shared.dto.BaseResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;
import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AdminRedisControllerTest {

	@Mock
	private RedisAdminService redisAdminService;

	private AdminRedisController controller;

	@BeforeEach
	void setUp() {
		controller = new AdminRedisController(redisAdminService);
	}

	@Test
	@DisplayName("getOverview returns Redis overview stats")
	void testGetOverview() {
		RedisServerOverviewDTO overview = RedisServerOverviewDTO.builder()
				.connected(true)
				.version("7.2.4")
				.totalKeys(42L)
				.usedMemoryHuman("12.5M")
				.hitRatioPercentage(98.5)
				.build();
		when(redisAdminService.getOverview()).thenReturn(overview);

		BaseResponse<RedisServerOverviewDTO> res = controller.getOverview();

		assertThat(res.isSuccess()).isTrue();
		assertThat(res.getData().getVersion()).isEqualTo("7.2.4");
		assertThat(res.getData().getTotalKeys()).isEqualTo(42L);
	}

	@Test
	@DisplayName("listKeys returns summary list of keys")
	void testListKeys() {
		List<RedisKeySummaryDTO> keys = List.of(
				RedisKeySummaryDTO.builder().key("CACHE:USER_POCKETS:1").type("string").ttlSeconds(3600L).category("Pockets Cache").build(),
				RedisKeySummaryDTO.builder().key("RATE_LIMIT:USER:99").type("string").ttlSeconds(45L).category("Rate Limit (User)").build()
		);
		when(redisAdminService.listKeys("*", null, 150)).thenReturn(keys);

		BaseResponse<List<RedisKeySummaryDTO>> res = controller.listKeys("*", null, 150);

		assertThat(res.isSuccess()).isTrue();
		assertThat(res.getData()).hasSize(2);
		assertThat(res.getData().get(0).getKey()).isEqualTo("CACHE:USER_POCKETS:1");
	}

	@Test
	@DisplayName("getKeyDetail returns key inspection details")
	void testGetKeyDetail() {
		RedisKeyDetailDTO detail = RedisKeyDetailDTO.builder()
				.key("CACHE:RATES:USD")
				.type("string")
				.ttlSeconds(7200L)
				.category("Exchange Rates")
				.valueString("{\"rate\":16250.0}")
				.build();
		when(redisAdminService.getKeyDetail("CACHE:RATES:USD")).thenReturn(detail);

		BaseResponse<RedisKeyDetailDTO> res = controller.getKeyDetail("CACHE:RATES:USD");

		assertThat(res.isSuccess()).isTrue();
		assertThat(res.getData().getKey()).isEqualTo("CACHE:RATES:USD");
		assertThat(res.getData().getValueString()).contains("16250.0");
	}

	@Test
	@DisplayName("deleteKey evicts single key")
	void testDeleteKey() {
		when(redisAdminService.deleteKey("CACHE:TEST:1")).thenReturn(true);

		BaseResponse<Map<String, Object>> res = controller.deleteKey("CACHE:TEST:1");

		assertThat(res.isSuccess()).isTrue();
		assertThat(res.getData().get("deleted")).isEqualTo(true);
	}

	@Test
	@DisplayName("deleteBatch evicts multiple keys")
	void testDeleteBatch() {
		DeleteBatchRequest req = DeleteBatchRequest.builder()
				.keys(List.of("k1", "k2", "k3"))
				.build();
		when(redisAdminService.deleteBatch(req.getKeys())).thenReturn(3L);

		BaseResponse<Map<String, Object>> res = controller.deleteBatch(req);

		assertThat(res.isSuccess()).isTrue();
		assertThat(res.getData().get("deletedCount")).isEqualTo(3L);
	}

	@Test
	@DisplayName("evictPattern purges pattern matched keys")
	void testEvictPattern() {
		EvictPatternRequest req = EvictPatternRequest.builder()
				.pattern("CACHE:USER_POCKETS:*")
				.build();
		when(redisAdminService.evictPattern("CACHE:USER_POCKETS:*")).thenReturn(8L);

		BaseResponse<Map<String, Object>> res = controller.evictPattern(req);

		assertThat(res.isSuccess()).isTrue();
		assertThat(res.getData().get("evictedCount")).isEqualTo(8L);
	}

	@Test
	@DisplayName("updateTtl changes key expiry")
	void testUpdateTtl() {
		UpdateTtlRequest req = UpdateTtlRequest.builder()
				.key("CACHE:EXPIRING")
				.ttlSeconds(1800L)
				.build();
		when(redisAdminService.updateTtl("CACHE:EXPIRING", 1800L)).thenReturn(true);

		BaseResponse<Map<String, Object>> res = controller.updateTtl(req);

		assertThat(res.isSuccess()).isTrue();
		assertThat(res.getData().get("updated")).isEqualTo(true);
	}

	@Test
	@DisplayName("resetRateLimit resets user or IP rate limits")
	void testResetRateLimit() {
		ResetRateLimitRequest req = ResetRateLimitRequest.builder()
				.targetType("USER")
				.identifier("101")
				.build();
		when(redisAdminService.resetRateLimit(req)).thenReturn(1L);

		BaseResponse<Map<String, Object>> res = controller.resetRateLimit(req);

		assertThat(res.isSuccess()).isTrue();
		assertThat(res.getData().get("resetCount")).isEqualTo(1L);
	}
}
