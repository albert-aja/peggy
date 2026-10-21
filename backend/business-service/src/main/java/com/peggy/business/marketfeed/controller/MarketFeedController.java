package com.peggy.business.marketfeed.controller;

import com.peggy.business.marketfeed.dto.MarketExchangeRatesDTO;
import com.peggy.business.marketfeed.dto.MarketFeedSyncResultDTO;
import com.peggy.business.marketfeed.service.MarketFeedService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

/**
 * Endpoints for currency market exchange rates and administrative scheduler controls.
 */
@RestController
@RequiredArgsConstructor
public class MarketFeedController {

	private final MarketFeedService marketFeedService;

	/**
	 * Client endpoint for latest exchange rates (read from Redis cache or pulled live).
	 * Aligns with mobile ApiDataService.getExchangeRates().
	 */
	@GetMapping("/api/currency/rates")
	public BaseResponse<MarketExchangeRatesDTO> getExchangeRates(
			@RequestParam(value = "base", defaultValue = "USD") String base) {
		return BaseResponse.ok(marketFeedService.getExchangeRates(base));
	}

	/**
	 * Administrative trigger to manually run an on-demand market feed pull and cache refresh.
	 */
	@PostMapping("/api/admin/scheduler/market-feeds/sync")
	public BaseResponse<MarketFeedSyncResultDTO> syncNow() {
		return BaseResponse.ok(marketFeedService.syncAllMarketFeeds());
	}

	/**
	 * Administrative telemetry endpoint returning scheduler configuration and cache metrics.
	 */
	@GetMapping("/api/admin/scheduler/market-feeds/status")
	public BaseResponse<Map<String, Object>> getStatus() {
		return BaseResponse.ok(marketFeedService.getSchedulerStatus());
	}
}
