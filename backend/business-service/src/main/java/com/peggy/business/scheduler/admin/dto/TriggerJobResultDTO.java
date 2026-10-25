package com.peggy.business.scheduler.admin.dto;

import com.fasterxml.jackson.annotation.JsonFormat;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.Map;

/**
 * Result returned immediately upon manual trigger completion.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class TriggerJobResultDTO {

	private String jobId;
	private String status; // SUCCESS, FAILED, SKIPPED
	private Long durationMs;
	private Integer itemsProcessed;
	private String message;
	private String executionLogId;

	@JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
	private LocalDateTime executedAt;

	private Map<String, Object> details;
}
