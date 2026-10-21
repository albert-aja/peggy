package com.peggy.business.subpocket.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.math.BigDecimal;

/**
 * Subpocket partitioning funds within a master pocket (e.g., credit, debit, deposit buckets).
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("subpockets")
public class Subpocket extends BaseEntity {

	private Long pocketId;
	private String label;
	private String type;
	private BigDecimal balance;
	private BigDecimal lockedAmount;
	private BigDecimal creditLimit;
	private Long createdBy;
}
