package com.peggy.business.historicalbalance.dto;

import com.fasterxml.jackson.annotation.JsonFormat;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDate;

/**
 * Balance change comparison between two historical dates.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class BalanceComparisonDTO {

	private Long pocketId;
	private String pocketName;
	private String currency;

	@JsonFormat(pattern = "yyyy-MM-dd")
	private LocalDate fromDate;

	@JsonFormat(pattern = "yyyy-MM-dd")
	private LocalDate toDate;

	private BigDecimal fromBalance;
	private BigDecimal toBalance;
	private BigDecimal absoluteChange;
	private BigDecimal percentageChange;
	private HistoricalCoverageStatus coverageStatus;
}
