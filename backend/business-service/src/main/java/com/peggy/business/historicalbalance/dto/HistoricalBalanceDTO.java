package com.peggy.business.historicalbalance.dto;

import com.fasterxml.jackson.annotation.JsonFormat;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDate;

/**
 * End-of-day balance representation for a single pocket on a historical date.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class HistoricalBalanceDTO {

	private Long pocketId;
	private String pocketName;
	private String pocketType;

	@JsonFormat(pattern = "yyyy-MM-dd")
	private LocalDate date;

	private BigDecimal balance;
	private String currency;
	private HistoricalCoverageStatus coverageStatus;
	private boolean reconstructionPending;
	private String notes;
}
