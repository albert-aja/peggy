package com.peggy.business.dataquality.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.EqualsAndHashCode;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

/**
 * Entity representing an identified financial or system data quality issue.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@EqualsAndHashCode(callSuper = true)
@TableName("data_quality_issues")
public class DataQualityIssue extends BaseEntity {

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
	private String details; // JSON structured payload
	private LocalDateTime firstDetectedAt;
	private LocalDateTime lastDetectedAt;
	private LocalDateTime resolvedAt;
}
