package com.peggy.business.rule.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * Condition evaluation criteria for a rule.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("rule_conditions")
public class RuleCondition extends BaseEntity {

	private Long ruleId;
	private String field;
	private String operator;
	private String value;
}
