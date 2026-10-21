package com.peggy.business.marketfeed.scheduler;

import com.peggy.business.marketfeed.config.MarketFeedProperties;
import com.peggy.business.marketfeed.dto.MarketFeedSyncResultDTO;
import com.peggy.business.marketfeed.service.MarketFeedService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/**
 * Enterprise background scheduler for pulling external financial market API feeds,
 * refreshing distributed Redis cache keys, and recording execution telemetry.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class MarketFeedPullScheduler {

	private final MarketFeedService marketFeedService;
	private final MarketFeedProperties properties;

	/**
	 * Pulls live market feeds periodically on a configurable cron schedule.
	 * Default: every 4 hours (0 0 *&#47;4 * * ?).
	 */
	@Scheduled(cron = "${peggy.scheduler.market-feeds.cron:0 0 */4 * * ?}")
	public MarketFeedSyncResultDTO pullMarketFeedsScheduled() {
		if (!properties.isEnabled()) {
			log.info("Market feed background scheduler is currently disabled via configuration.");
			return MarketFeedSyncResultDTO.builder()
					.status("SKIPPED")
					.message("Scheduler disabled")
					.build();
		}

		log.info("Triggering scheduled background pull for external market API feeds...");
		try {
			MarketFeedSyncResultDTO result = marketFeedService.syncAllMarketFeeds();
			log.info("Market feed scheduled sync finished with status={}, updated={}/{}, duration={}ms",
					result.getStatus(), result.getCurrenciesUpdated(),
					properties.getSupportedCurrencies().size(), result.getDurationMs());
			return result;
		} catch (Exception e) {
			log.error("Unhandled error during scheduled market feed pull", e);
			return MarketFeedSyncResultDTO.builder()
					.status("FAILED")
					.message(e.getMessage())
					.build();
		}
	}
}
