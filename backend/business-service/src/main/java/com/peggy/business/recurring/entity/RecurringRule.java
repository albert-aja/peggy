package com.peggy.business.recurring.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * A recurring income/expense rule (e.g. monthly subscription) that spawns transactions.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("recurring_rules")
public class RecurringRule extends BaseEntity {

	private Long userId;
	private BigDecimal amount;
	private String type;
	private Long pocketId;
	private Long categoryId;
	private String frequency;
	private Integer interval;
	private LocalDateTime nextExecutionAt;
	private Boolean isActive;
}
