package com.peggy.business.marketfeed;

import com.peggy.business.marketfeed.controller.MarketFeedController;
import com.peggy.business.marketfeed.dto.MarketExchangeRatesDTO;
import com.peggy.business.marketfeed.dto.MarketFeedSyncResultDTO;
import com.peggy.business.marketfeed.service.MarketFeedService;
import com.peggy.shared.dto.BaseResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class MarketFeedControllerTest {

	@Mock
	private MarketFeedService marketFeedService;

	private MarketFeedController controller;

	@BeforeEach
	void setUp() {
		controller = new MarketFeedController(marketFeedService);
	}

	@Test
	@DisplayName("GET /api/currency/rates delegates to marketFeedService.getExchangeRates")
	void testGetExchangeRates() {
		MarketExchangeRatesDTO mockDto = MarketExchangeRatesDTO.builder()
				.baseCurrency("USD")
				.rates(Map.of("IDR", BigDecimal.valueOf(15850.0)))
				.provider("Open Exchange API")
				.cached(true)
				.build();
		when(marketFeedService.getExchangeRates("USD")).thenReturn(mockDto);

		BaseResponse<MarketExchangeRatesDTO> response = controller.getExchangeRates("USD");

		assertThat(response).isNotNull();
		assertThat(response.isSuccess()).isTrue();
		assertThat(response.getData().getBaseCurrency()).isEqualTo("USD");
		assertThat(response.getData().getRates()).containsKey("IDR");
		verify(marketFeedService).getExchangeRates("USD");
	}

	@Test
	@DisplayName("POST /api/admin/scheduler/market-feeds/sync triggers manual sync")
	void testSyncNow() {
		MarketFeedSyncResultDTO mockResult = MarketFeedSyncResultDTO.builder()
				.status("SUCCESS")
				.currenciesUpdated(7)
				.build();
		when(marketFeedService.syncAllMarketFeeds()).thenReturn(mockResult);

		BaseResponse<MarketFeedSyncResultDTO> response = controller.syncNow();

		assertThat(response).isNotNull();
		assertThat(response.isSuccess()).isTrue();
		assertThat(response.getData().getCurrenciesUpdated()).isEqualTo(7);
		verify(marketFeedService).syncAllMarketFeeds();
	}

	@Test
	@DisplayName("GET /api/admin/scheduler/market-feeds/status returns telemetry")
	void testGetStatus() {
		when(marketFeedService.getSchedulerStatus()).thenReturn(Map.of("schedulerEnabled", true));

		BaseResponse<Map<String, Object>> response = controller.getStatus();

		assertThat(response).isNotNull();
		assertThat(response.isSuccess()).isTrue();
		assertThat(response.getData()).containsEntry("schedulerEnabled", true);
		verify(marketFeedService).getSchedulerStatus();
	}
}
