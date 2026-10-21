package com.peggy.business.marketfeed;

import com.peggy.business.marketfeed.config.MarketFeedProperties;
import com.peggy.business.marketfeed.dto.MarketFeedSyncResultDTO;
import com.peggy.business.marketfeed.scheduler.MarketFeedPullScheduler;
import com.peggy.business.marketfeed.service.MarketFeedService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class MarketFeedPullSchedulerTest {

	@Mock
	private MarketFeedService marketFeedService;

	private MarketFeedProperties properties;
	private MarketFeedPullScheduler scheduler;

	@BeforeEach
	void setUp() {
		properties = new MarketFeedProperties();
		properties.setEnabled(true);
		properties.setSupportedCurrencies(List.of("USD", "IDR"));
		scheduler = new MarketFeedPullScheduler(marketFeedService, properties);
	}

	@Test
	@DisplayName("pullMarketFeedsScheduled triggers marketFeedService when enabled")
	void testPullMarketFeedsScheduled_Enabled() {
		MarketFeedSyncResultDTO mockResult = MarketFeedSyncResultDTO.builder()
				.status("SUCCESS")
				.executionKey("market-feed-sync-202610202100")
				.currenciesUpdated(2)
				.durationMs(120)
				.build();
		when(marketFeedService.syncAllMarketFeeds()).thenReturn(mockResult);

		MarketFeedSyncResultDTO result = scheduler.pullMarketFeedsScheduled();

		assertThat(result).isNotNull();
		assertThat(result.getStatus()).isEqualTo("SUCCESS");
		verify(marketFeedService, times(1)).syncAllMarketFeeds();
	}

	@Test
	@DisplayName("pullMarketFeedsScheduled skips execution when properties.isEnabled is false")
	void testPullMarketFeedsScheduled_Disabled() {
		properties.setEnabled(false);

		MarketFeedSyncResultDTO result = scheduler.pullMarketFeedsScheduled();

		assertThat(result).isNotNull();
		assertThat(result.getStatus()).isEqualTo("SKIPPED");
		verify(marketFeedService, never()).syncAllMarketFeeds();
	}

	@Test
	@DisplayName("pullMarketFeedsScheduled catches exceptions and returns FAILED status gracefully")
	void testPullMarketFeedsScheduled_ExceptionHandling() {
		when(marketFeedService.syncAllMarketFeeds()).thenThrow(new RuntimeException("Connection timed out"));

		MarketFeedSyncResultDTO result = scheduler.pullMarketFeedsScheduled();

		assertThat(result).isNotNull();
		assertThat(result.getStatus()).isEqualTo("FAILED");
		assertThat(result.getMessage()).contains("Connection timed out");
	}
}
