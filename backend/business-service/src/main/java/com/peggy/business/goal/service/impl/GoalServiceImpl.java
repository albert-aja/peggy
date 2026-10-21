package com.peggy.business.goal.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.goal.entity.Goal;
import com.peggy.business.goal.mapper.GoalMapper;
import com.peggy.business.goal.service.GoalService;
import org.springframework.stereotype.Service;

import java.util.List;

/**
 * Default implementation of {@link GoalService}.
 */
@Service
public class GoalServiceImpl extends ServiceImpl<GoalMapper, Goal> implements GoalService {

	@Override
	public List<Goal> listByUserId(Long userId) {
		return lambdaQuery().eq(Goal::getUserId, userId).list();
	}
}
