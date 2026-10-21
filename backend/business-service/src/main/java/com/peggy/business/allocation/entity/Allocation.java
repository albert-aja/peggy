package com.peggy.business.allocation.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Budgeted allocation envelope within a subpocket.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("allocations")
public class Allocation extends BaseEntity {

	private Long subpocketId;
	private String name;
	private String type; // unassigned, category, etc.
	private BigDecimal balance;
	private BigDecimal targetAmount;
	private LocalDateTime targetDate;
	private Integer itemOrder;
	private Boolean isLocked;
	private Boolean isArchived;
	private Long createdBy;
}
