package com.peggy.business.historicalbalance.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.time.LocalDate;

/**
 * Tracks snapshot generation and reconstruction executions for operational visibility and audit.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("historical_balance_jobs")
public class HistoricalBalanceJob extends BaseEntity {

	private Long userId;
	private Long pocketId;
	private String jobType;
	private LocalDate fromDate;
	private LocalDate toDate;
	private String status;
	private Integer totalSnapshots;
	private Integer processedSnapshots;
	private Long executionTimeMs;
	private String errorMessage;
}
