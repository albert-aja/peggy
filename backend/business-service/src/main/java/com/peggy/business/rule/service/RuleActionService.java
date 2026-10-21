package com.peggy.business.rule.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.rule.entity.RuleAction;

import java.util.List;

public interface RuleActionService extends IService<RuleAction> {

	List<RuleAction> listByRuleId(Long ruleId);
}
