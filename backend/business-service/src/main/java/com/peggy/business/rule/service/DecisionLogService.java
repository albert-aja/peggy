package com.peggy.business.rule.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.rule.entity.DecisionLog;

import java.util.List;

public interface DecisionLogService extends IService<DecisionLog> {

	List<DecisionLog> listByUserId(Long userId);

	List<DecisionLog> listByTransactionId(Long transactionId);
}
