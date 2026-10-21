package com.peggy.business.recurring.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.recurring.entity.RecurringRule;

import java.time.LocalDateTime;
import java.util.List;

/**
 * Service contract for {@code RecurringRule}.
 */
public interface RecurringRuleService extends IService<RecurringRule> {

	List<RecurringRule> listByUserId(Long userId);

	/**
	 * Rules due for execution at or before {@code now} and currently active - used by the scheduler.
	 */
	List<RecurringRule> listDue(LocalDateTime now);
}
