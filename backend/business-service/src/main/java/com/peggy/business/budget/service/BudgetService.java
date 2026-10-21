package com.peggy.business.budget.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.budget.entity.Budget;

import java.util.List;

/**
 * Service contract for {@code Budget}.
 */
public interface BudgetService extends IService<Budget> {

	List<Budget> listByUserId(Long userId);
}
