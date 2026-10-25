package com.peggy.business.scheduler.admin.dto;

import com.fasterxml.jackson.annotation.JsonFormat;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.Map;

/**
 * Execution history audit log entry for Spring Boot cron jobs.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ScheduledJobExecutionLogDTO {

	private String id;
	private String jobId;
	private String jobName;
	private String triggeredBy; // CRON, ADMIN_MANUAL

	@JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
	private LocalDateTime startTime;

	@JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
	private LocalDateTime endTime;

	private Long durationMs;
	private String status; // SUCCESS, FAILED, RUNNING, SKIPPED
	private Integer itemsProcessed;
	private String summary;
	private Map<String, Object> metadata;
	private String errorMessage;
}
