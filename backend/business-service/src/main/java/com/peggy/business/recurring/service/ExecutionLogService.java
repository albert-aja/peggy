package com.peggy.business.recurring.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.recurring.entity.ExecutionLog;

import java.util.List;

public interface ExecutionLogService extends IService<ExecutionLog> {

	List<ExecutionLog> listByUserId(Long userId);

	/**
	 * Looks up a prior execution log by idempotency key, for a given user.
	 */
	ExecutionLog findByExecutionKey(Long userId, String executionKey);
}
