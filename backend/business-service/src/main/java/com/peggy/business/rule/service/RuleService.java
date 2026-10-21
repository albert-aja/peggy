package com.peggy.business.rule.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.rule.entity.Rule;

import java.util.List;

public interface RuleService extends IService<Rule> {

	List<Rule> listByUserId(Long userId);
}
