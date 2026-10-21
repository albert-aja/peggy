package com.peggy.business.rule.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.rule.entity.Rule;
import com.peggy.business.rule.mapper.RuleMapper;
import com.peggy.business.rule.service.RuleService;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class RuleServiceImpl extends ServiceImpl<RuleMapper, Rule> implements RuleService {

	@Override
	public List<Rule> listByUserId(Long userId) {
		return lambdaQuery().eq(Rule::getUserId, userId).list();
	}
}
