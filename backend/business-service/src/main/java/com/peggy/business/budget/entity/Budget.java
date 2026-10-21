package com.peggy.business.budget.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Spending limit configured for a category over a period.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("budgets")
public class Budget extends BaseEntity {

	private Long userId;
	private Long categoryId;
	private BigDecimal amount;
	private String period;
	private LocalDateTime startDate;
	private LocalDateTime endDate;
}
