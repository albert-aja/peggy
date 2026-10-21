package com.peggy.business.recurring.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.recurring.entity.RecurringRule;
import com.peggy.business.recurring.mapper.RecurringRuleMapper;
import com.peggy.business.recurring.service.RecurringRuleService;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.List;

/**
 * Default implementation of {@link RecurringRuleService}.
 */
@Service
public class RecurringRuleServiceImpl extends ServiceImpl<RecurringRuleMapper, RecurringRule> implements RecurringRuleService {

	@Override
	public List<RecurringRule> listByUserId(Long userId) {
		return lambdaQuery().eq(RecurringRule::getUserId, userId).list();
	}

	@Override
	public List<RecurringRule> listDue(LocalDateTime now) {
		return lambdaQuery()
				.eq(RecurringRule::getIsActive, true)
				.le(RecurringRule::getNextExecutionAt, now)
				.list();
	}
}
