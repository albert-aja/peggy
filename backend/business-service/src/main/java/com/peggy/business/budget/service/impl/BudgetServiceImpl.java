package com.peggy.business.budget.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.budget.entity.Budget;
import com.peggy.business.budget.mapper.BudgetMapper;
import com.peggy.business.budget.service.BudgetService;
import org.springframework.stereotype.Service;

import java.util.List;

/**
 * Default implementation of {@link BudgetService}.
 */
@Service
public class BudgetServiceImpl extends ServiceImpl<BudgetMapper, Budget> implements BudgetService {

	@Override
	public List<Budget> listByUserId(Long userId) {
		return lambdaQuery().eq(Budget::getUserId, userId).list();
	}
}
