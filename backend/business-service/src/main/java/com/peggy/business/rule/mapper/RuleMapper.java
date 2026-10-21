package com.peggy.business.rule.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.peggy.business.rule.entity.Rule;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface RuleMapper extends BaseMapper<Rule> {
}
