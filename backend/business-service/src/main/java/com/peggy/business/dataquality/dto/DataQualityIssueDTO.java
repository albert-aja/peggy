package com.peggy.business.dataquality.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.List;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class DataQualityIssueDTO {

	private Long id;
	private String issueCode;
	private String severity; // CRITICAL, HIGH, MEDIUM, LOW, INFO
	private String status;   // OPEN, ACKNOWLEDGED, RESOLVED, DISMISSED
	private String scopeType; // USER, POCKET, SYSTEM
	private Long scopeId;
	private Long userId;
	private String resourceType; // TRANSACTION, POCKET, JOB, DATA_FEED, SNAPSHOT, SYNC_OUTBOX, SYSTEM
	private String resourceId;
	private String deduplicationKey;
	private String title;
	private String description;
	private String details;
	private LocalDateTime firstDetectedAt;
	private LocalDateTime lastDetectedAt;
	private LocalDateTime resolvedAt;
	private LocalDateTime createTime;

	private List<DataQualityIssueEventDTO> events;
}
