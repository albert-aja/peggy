package com.peggy.business.rule.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.rule.entity.RuleCondition;

import java.util.List;

public interface RuleConditionService extends IService<RuleCondition> {

	List<RuleCondition> listByRuleId(Long ruleId);
}
