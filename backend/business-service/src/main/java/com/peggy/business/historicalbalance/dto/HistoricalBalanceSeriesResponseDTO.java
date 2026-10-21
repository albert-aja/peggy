package com.peggy.business.historicalbalance.dto;

import com.fasterxml.jackson.annotation.JsonFormat;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

/**
 * Chronologically ordered historical balance series for a pocket or portfolio.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class HistoricalBalanceSeriesResponseDTO {

	private Long pocketId;
	private String pocketName;
	private String currency;

	@JsonFormat(pattern = "yyyy-MM-dd")
	private LocalDate from;

	@JsonFormat(pattern = "yyyy-MM-dd")
	private LocalDate to;

	private String interval;
	private BigDecimal startingBalance;
	private BigDecimal endingBalance;
	private BigDecimal netChange;
	private BigDecimal percentageChange;
	private HistoricalCoverageStatus overallCoverage;
	private boolean reconstructionPending;
	private List<HistoricalBalanceSeriesPointDTO> series;
}
