package com.peggy.business.marketfeed.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

/**
 * Audit and execution summary DTO for market feed synchronization runs.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class MarketFeedSyncResultDTO {

	private String status;
	private String executionKey;
	private int currenciesUpdated;
	private List<String> updatedCurrencies;
	private List<String> failedCurrencies;
	private long durationMs;
	private String provider;
	private String timestamp;
	private String message;
}
