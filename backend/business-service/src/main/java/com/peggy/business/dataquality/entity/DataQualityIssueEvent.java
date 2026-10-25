package com.peggy.business.dataquality.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.EqualsAndHashCode;
import lombok.NoArgsConstructor;

/**
 * Audit log entry for lifecycle status transitions on data quality issues.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@EqualsAndHashCode(callSuper = true)
@TableName("data_quality_issue_events")
public class DataQualityIssueEvent extends BaseEntity {

	private Long issueId;
	private String actorId;
	private String action; // DETECTED, ACKNOWLEDGED, RESOLVED, DISMISSED, REOPENED, RECHECKED
	private String previousStatus;
	private String newStatus;
	private String note;
}
