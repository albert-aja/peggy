package com.peggy.business.rule.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.math.BigDecimal;

/**
 * Log entry recording an automated rule decision for a transaction.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("decision_logs")
public class DecisionLog extends BaseEntity {

	private Long userId;
	private Long transactionId;
	private Long ruleId;
	private BigDecimal confidenceScore;
}
