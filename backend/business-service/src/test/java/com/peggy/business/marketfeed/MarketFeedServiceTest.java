package com.peggy.business.marketfeed;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.business.infrastructure.cache.RedisKeyConstants;
import com.peggy.business.infrastructure.cache.RedisService;
import com.peggy.business.marketfeed.config.MarketFeedProperties;
import com.peggy.business.marketfeed.dto.MarketExchangeRatesDTO;
import com.peggy.business.marketfeed.dto.MarketFeedSyncResultDTO;
import com.peggy.business.marketfeed.service.MarketFeedService;
import com.peggy.business.marketfeed.service.impl.MarketFeedServiceImpl;
import com.peggy.business.recurring.entity.ExecutionLog;
import com.peggy.business.recurring.service.ExecutionLogService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import java.util.concurrent.TimeUnit;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class MarketFeedServiceTest {

	@Mock
	private RedisService redisService;

	@Mock
	private ExecutionLogService executionLogService;

	private MarketFeedProperties properties;
	private ObjectMapper objectMapper;
	private MarketFeedService marketFeedService;

	@BeforeEach
	void setUp() {
		properties = new MarketFeedProperties();
		properties.setEnabled(true);
		properties.setCron("0 0 */4 * * ?");
		properties.setOpenExchangeUrl("http://127.0.0.1:59999/invalid-endpoint-for-test/");
		properties.setTimeoutSeconds(1);
		properties.setCacheTtlHours(6);
		properties.setSupportedCurrencies(List.of("USD", "IDR", "EUR", "SGD"));

		objectMapper = new ObjectMapper();
		marketFeedService = new MarketFeedServiceImpl(redisService, executionLogService, properties, objectMapper);
	}

	@Test
	@DisplayName("getExchangeRates returns cached DTO with cached=true when present in Redis")
	void testGetExchangeRates_CacheHit() throws Exception {
		String cacheKey = String.format(RedisKeyConstants.EXCHANGE_RATES_CACHE, "USD");
		MarketExchangeRatesDTO cachedDto = MarketExchangeRatesDTO.builder()
				.baseCurrency("USD")
				.rates(Map.of("IDR", BigDecimal.valueOf(15900.0), "EUR", BigDecimal.valueOf(0.92)))
				.lastUpdated("2026-10-20T20:00:00Z")
				.provider("Redis Cache Provider")
				.cached(false)
				.build();
		when(redisService.get(cacheKey)).thenReturn(objectMapper.writeValueAsString(cachedDto));

		MarketExchangeRatesDTO result = marketFeedService.getExchangeRates("USD");

		assertThat(result).isNotNull();
		assertThat(result.getBaseCurrency()).isEqualTo("USD");
		assertThat(result.isCached()).isTrue();
		assertThat(result.getRates()).containsKey("IDR");
		assertThat(result.getRates().get("IDR")).isEqualTo(BigDecimal.valueOf(15900.0));
		verify(redisService, never()).setWithTtl(anyString(), any(), anyLong(), any());
	}

	@Test
	@DisplayName("getExchangeRates falls back to curated baseline and caches result on network error")
	void testGetExchangeRates_FallbackOnNetworkFailure() {
		String cacheKey = String.format(RedisKeyConstants.EXCHANGE_RATES_CACHE, "USD");
		when(redisService.get(cacheKey)).thenReturn(null);

		MarketExchangeRatesDTO result = marketFeedService.getExchangeRates("USD");

		assertThat(result).isNotNull();
		assertThat(result.getBaseCurrency()).isEqualTo("USD");
		assertThat(result.isCached()).isFalse();
		assertThat(result.getProvider()).contains("Peggy Market Engine");
		assertThat(result.getRates()).containsKey("IDR");
		assertThat(result.getRates().get("IDR")).isEqualByComparingTo(BigDecimal.valueOf(15850.00));
		assertThat(result.getRates()).containsKey("EUR");

		// Verifies fallback was cached into Redis
		verify(redisService).setWithTtl(eq(cacheKey), anyString(), eq(1L), eq(TimeUnit.HOURS));
	}

	@Test
	@DisplayName("getExchangeRates handles cross-currency baseline calculation for IDR base")
	void testGetExchangeRates_CrossRateCalculation() {
		String cacheKey = String.format(RedisKeyConstants.EXCHANGE_RATES_CACHE, "IDR");
		when(redisService.get(cacheKey)).thenReturn(null);

		MarketExchangeRatesDTO result = marketFeedService.getExchangeRates("IDR");

		assertThat(result).isNotNull();
		assertThat(result.getBaseCurrency()).isEqualTo("IDR");
		assertThat(result.getRates()).containsKey("USD");
		// 1 / 15850 ~= 0.00006309
		BigDecimal usdRate = result.getRates().get("USD");
		assertThat(usdRate).isPositive();
		assertThat(usdRate).isLessThan(BigDecimal.ONE);
	}

	@Test
	@DisplayName("syncAllMarketFeeds audits execution in execution_logs table")
	void testSyncAllMarketFeeds_RecordsAuditLog() {
		MarketFeedSyncResultDTO result = marketFeedService.syncAllMarketFeeds();

		assertThat(result).isNotNull();
		assertThat(result.getExecutionKey()).startsWith("market-feed-sync-");
		assertThat(result.getDurationMs()).isGreaterThanOrEqualTo(0);

		ArgumentCaptor<ExecutionLog> logCaptor = ArgumentCaptor.forClass(ExecutionLog.class);
		verify(executionLogService).save(logCaptor.capture());

		ExecutionLog savedLog = logCaptor.getValue();
		assertThat(savedLog.getExecutionType()).isEqualTo("market_feed");
		assertThat(savedLog.getExecutionKey()).isEqualTo(result.getExecutionKey());
		assertThat(savedLog.getUserId()).isEqualTo(0L);
		assertThat(savedLog.getMetadata()).contains("updatedCurrencies");
	}

	@Test
	@DisplayName("getSchedulerStatus reports configuration and active Redis cached count")
	void testGetSchedulerStatus() {
		when(redisService.exists(String.format(RedisKeyConstants.EXCHANGE_RATES_CACHE, "USD"))).thenReturn(true);
		when(redisService.exists(String.format(RedisKeyConstants.EXCHANGE_RATES_CACHE, "IDR"))).thenReturn(true);
		when(redisService.exists(String.format(RedisKeyConstants.EXCHANGE_RATES_CACHE, "EUR"))).thenReturn(false);
		when(redisService.exists(String.format(RedisKeyConstants.EXCHANGE_RATES_CACHE, "SGD"))).thenReturn(false);

		Map<String, Object> status = marketFeedService.getSchedulerStatus();

		assertThat(status.get("schedulerEnabled")).isEqualTo(true);
		assertThat(status.get("cronExpression")).isEqualTo("0 0 */4 * * ?");
		@SuppressWarnings("unchecked")
		List<String> cached = (List<String>) status.get("cachedCurrencies");
		assertThat(cached).containsExactlyInAnyOrder("USD", "IDR");
		assertThat(status.get("cachedRatio")).isEqualTo("2/4");
	}
}
