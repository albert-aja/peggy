package com.peggy.business.marketfeed.service;

import com.peggy.business.marketfeed.dto.MarketExchangeRatesDTO;
import com.peggy.business.marketfeed.dto.MarketFeedSyncResultDTO;

import java.util.Map;

/**
 * Service contract for live external market rate feeds, caching, and batch synchronization.
 */
public interface MarketFeedService {

	/**
	 * Retrieves real-time exchange rates for the given base currency.
	 * Checks Redis first; if missing, pulls from external API or deterministic fallback.
	 */
	MarketExchangeRatesDTO getExchangeRates(String base);

	/**
	 * Synchronizes all supported currencies against external market feeds.
	 * Caches results in Redis with TTL and records audit logs into execution_logs.
	 */
	MarketFeedSyncResultDTO syncAllMarketFeeds();

	/**
	 * Returns runtime scheduler status, Redis connectivity, and cached currency metrics.
	 */
	Map<String, Object> getSchedulerStatus();
}
