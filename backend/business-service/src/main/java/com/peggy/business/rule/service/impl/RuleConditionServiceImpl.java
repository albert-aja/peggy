package com.peggy.business.rule.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.rule.entity.RuleCondition;
import com.peggy.business.rule.mapper.RuleConditionMapper;
import com.peggy.business.rule.service.RuleConditionService;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class RuleConditionServiceImpl
		extends ServiceImpl<RuleConditionMapper, RuleCondition>
		implements RuleConditionService {

	@Override
	public List<RuleCondition> listByRuleId(Long ruleId) {
		return lambdaQuery().eq(RuleCondition::getRuleId, ruleId).list();
	}
}
