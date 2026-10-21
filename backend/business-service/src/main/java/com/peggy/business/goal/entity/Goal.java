package com.peggy.business.goal.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Savings goal tracked for a user.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("goals")
public class Goal extends BaseEntity {

	private Long userId;
	private String name;
	private BigDecimal targetAmount;
	private BigDecimal currentAmount;
	private LocalDateTime targetDate;
}
