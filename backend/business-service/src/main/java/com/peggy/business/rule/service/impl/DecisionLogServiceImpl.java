package com.peggy.business.rule.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.rule.entity.DecisionLog;
import com.peggy.business.rule.mapper.DecisionLogMapper;
import com.peggy.business.rule.service.DecisionLogService;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class DecisionLogServiceImpl
		extends ServiceImpl<DecisionLogMapper, DecisionLog>
		implements DecisionLogService {

	@Override
	public List<DecisionLog> listByUserId(Long userId) {
		return lambdaQuery().eq(DecisionLog::getUserId, userId).list();
	}

	@Override
	public List<DecisionLog> listByTransactionId(Long transactionId) {
		return lambdaQuery().eq(DecisionLog::getTransactionId, transactionId).list();
	}
}
