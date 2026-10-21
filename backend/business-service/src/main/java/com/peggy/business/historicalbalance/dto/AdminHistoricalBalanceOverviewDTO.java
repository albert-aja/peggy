package com.peggy.business.historicalbalance.dto;

import com.fasterxml.jackson.annotation.JsonFormat;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDate;
import java.time.LocalDateTime;

/**
 * High-level system metrics on snapshots, freshness, jobs, and starting balances.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class AdminHistoricalBalanceOverviewDTO {

	private long totalSnapshots;
	private long staleSnapshots;
	private long totalOpeningBalances;
	private long pendingJobs;
	private long failedJobs;
	private LocalDateTime lastSnapshotRunAt;

	@JsonFormat(pattern = "yyyy-MM-dd")
	private LocalDate latestSnapshotDate;
}
