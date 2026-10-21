package com.peggy.business.recurring.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * A recurring interest-accrual source configured on a pocket.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("interest_sources")
public class InterestSource extends BaseEntity {

	private Long userId;
	private Long pocketId;
	private BigDecimal rate;
	private String calculationMethod;
	private LocalDateTime nextExecutionAt;
	private Boolean isActive;
}
