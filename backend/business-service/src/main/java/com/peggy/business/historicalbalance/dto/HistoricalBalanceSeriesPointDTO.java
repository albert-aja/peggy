package com.peggy.business.historicalbalance.dto;

import com.fasterxml.jackson.annotation.JsonFormat;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDate;

/**
 * A single datapoint in a historical balance time series suitable for plotting line charts.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class HistoricalBalanceSeriesPointDTO {

	@JsonFormat(pattern = "yyyy-MM-dd")
	private LocalDate date;

	private BigDecimal balance;
	private String currency;
	private HistoricalCoverageStatus coverageStatus;
	private int transactionCount;
	private BigDecimal netChange;
}
