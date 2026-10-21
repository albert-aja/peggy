package com.peggy.business.goal.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.goal.entity.Goal;

import java.util.List;

/**
 * Service contract for {@code Goal}.
 */
public interface GoalService extends IService<Goal> {

	List<Goal> listByUserId(Long userId);
}
