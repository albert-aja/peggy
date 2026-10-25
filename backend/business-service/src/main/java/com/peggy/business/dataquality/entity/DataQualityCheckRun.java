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
 * Entity tracking execution history and outcomes of scheduled or manual quality checks.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@EqualsAndHashCode(callSuper = true)
@TableName("data_quality_check_runs")
public class DataQualityCheckRun extends BaseEntity {

	private String checkCode;
	private String scopeType; // USER, POCKET, SYSTEM
	private Long scopeId;
	private String status;    // RUNNING, SUCCESS, FAILED
	private LocalDateTime startedAt;
	private LocalDateTime finishedAt;
	private Integer findingsCount;
	private String errorSummary;
	private String triggeredBy;
}
