package com.peggy.business.historicalbalance.dto;

import com.fasterxml.jackson.annotation.JsonFormat;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDate;
import java.time.LocalDateTime;

/**
 * Operational DTO for snapshot generation and reconstruction background jobs.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class HistoricalBalanceJobDTO {

	private Long id;
	private Long userId;
	private Long pocketId;
	private String pocketName;
	private String jobType;

	@JsonFormat(pattern = "yyyy-MM-dd")
	private LocalDate fromDate;

	@JsonFormat(pattern = "yyyy-MM-dd")
	private LocalDate toDate;

	private String status;
	private Integer totalSnapshots;
	private Integer processedSnapshots;
	private Long executionTimeMs;
	private String errorMessage;
	private LocalDateTime createTime;
	private LocalDateTime updateTime;
}
