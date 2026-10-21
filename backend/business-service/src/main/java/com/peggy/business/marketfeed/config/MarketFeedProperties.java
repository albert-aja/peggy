package com.peggy.business.marketfeed.config;

import lombok.Data;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.stereotype.Component;

import java.util.List;

/**
 * Configuration properties for automated market feed pulling and caching.
 */
@Data
@Component
@ConfigurationProperties(prefix = "peggy.scheduler.market-feeds")
public class MarketFeedProperties {

	/**
	 * Whether the background market feed scheduler is enabled.
	 */
	private boolean enabled = true;

	/**
	 * Cron expression for background pull (default every 4 hours).
	 */
	private String cron = "0 0 */4 * * ?";

	/**
	 * Base URL for public exchange rates API provider.
	 */
	private String openExchangeUrl = "https://open.er-api.com/v6/latest/";

	/**
	 * HTTP connect/read timeout in seconds.
	 */
	private int timeoutSeconds = 5;

	/**
	 * Redis cache TTL in hours.
	 */
	private long cacheTtlHours = 6;

	/**
	 * List of core currencies to pull and cache during each scheduled run.
	 */
	private List<String> supportedCurrencies = List.of(
			"USD", "IDR", "EUR", "SGD", "MYR", "GBP", "JPY", "AUD"
	);
}
