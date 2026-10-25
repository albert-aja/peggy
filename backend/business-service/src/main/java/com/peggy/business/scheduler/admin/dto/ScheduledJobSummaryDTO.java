package com.peggy.business.scheduler.admin.dto;

import com.fasterxml.jackson.annotation.JsonFormat;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.List;

/**
 * Overview summary and telemetry for a registered Spring Boot scheduler.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ScheduledJobSummaryDTO {

	private String jobId;
	private String name;
	private String group;
	private String description;
	private String cronExpression;
	private String humanSchedule;
	private boolean enabled;
	private String status; // IDLE, RUNNING, PAUSED, ERROR

	@JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
	private LocalDateTime lastRunTime;

	private Long lastDurationMs;
	private String lastStatus; // SUCCESS, FAILED, SKIPPED
	private String lastSummary;

	@JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
	private LocalDateTime nextRunTime;

	private long totalRuns;
	private long successRuns;
	private long failedRuns;
	private double averageDurationMs;

	private List<String> supportedParameters;
}
