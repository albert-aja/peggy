package com.peggy.business.recurring.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.recurring.entity.ExecutionLog;
import com.peggy.business.recurring.mapper.ExecutionLogMapper;
import com.peggy.business.recurring.service.ExecutionLogService;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class ExecutionLogServiceImpl extends ServiceImpl<ExecutionLogMapper, ExecutionLog> implements ExecutionLogService {

	@Override
	public List<ExecutionLog> listByUserId(Long userId) {
		return lambdaQuery().eq(ExecutionLog::getUserId, userId).list();
	}

	@Override
	public ExecutionLog findByExecutionKey(Long userId, String executionKey) {
		return lambdaQuery()
				.eq(ExecutionLog::getUserId, userId)
				.eq(ExecutionLog::getExecutionKey, executionKey)
				.one();
	}
}
