package com.peggy.business.historicalbalance.dto;

import com.fasterxml.jackson.annotation.JsonFormat;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDate;
import java.util.List;

/**
 * Combined historical balance across all authorized pockets for a user on a specified date.
 * Groups totals by currency to avoid invalid arithmetic additions across currencies.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class CombinedHistoricalBalanceDTO {

	@JsonFormat(pattern = "yyyy-MM-dd")
	private LocalDate date;

	private List<CurrencyBalanceDTO> balancesByCurrency;
	private int totalPockets;
	private HistoricalCoverageStatus overallCoverage;
	private boolean reconstructionPending;
}
