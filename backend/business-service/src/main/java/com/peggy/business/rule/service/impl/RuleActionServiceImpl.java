package com.peggy.business.rule.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.rule.entity.RuleAction;
import com.peggy.business.rule.mapper.RuleActionMapper;
import com.peggy.business.rule.service.RuleActionService;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class RuleActionServiceImpl
		extends ServiceImpl<RuleActionMapper, RuleAction>
		implements RuleActionService {

	@Override
	public List<RuleAction> listByRuleId(Long ruleId) {
		return lambdaQuery().eq(RuleAction::getRuleId, ruleId).list();
	}
}
