package com.peggy.business.goal.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * A fixed-term deposit placed against a pocket (principal + interest rate over a date range).
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("deposits")
public class Deposit extends BaseEntity {

	private Long userId;
	private Long pocketId;
	private BigDecimal principal;
	private BigDecimal interestRate;
	private LocalDateTime startDate;
	private LocalDateTime endDate;
}
