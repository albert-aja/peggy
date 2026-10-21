package com.peggy.business.rule.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * Action to perform when rule conditions match.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("rule_actions")
public class RuleAction extends BaseEntity {

	private Long ruleId;
	private String actionType;
	private String actionValue;
}
