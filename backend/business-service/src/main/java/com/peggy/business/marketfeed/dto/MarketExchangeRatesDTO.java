package com.peggy.business.marketfeed.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.util.Map;

/**
 * High-performance market exchange rates response DTO.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class MarketExchangeRatesDTO {

	private String baseCurrency;
	private Map<String, BigDecimal> rates;
	private String lastUpdated;
	private String provider;
	private boolean cached;
}
