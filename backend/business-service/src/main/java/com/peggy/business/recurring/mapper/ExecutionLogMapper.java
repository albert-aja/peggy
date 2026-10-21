package com.peggy.business.recurring.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.peggy.business.recurring.entity.ExecutionLog;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface ExecutionLogMapper extends BaseMapper<ExecutionLog> {
}
