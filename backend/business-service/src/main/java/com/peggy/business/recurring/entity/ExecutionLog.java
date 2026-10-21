package com.peggy.business.recurring.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.time.LocalDateTime;

/**
 * An audit record of a single recurring-rule or interest-source execution attempt.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("execution_logs")
public class ExecutionLog extends BaseEntity {

	private Long userId;
	private String executionType;
	private Long referenceId;
	private String executionKey;
	private String status;
	private String metadata;
	private LocalDateTime executedAt;
}
