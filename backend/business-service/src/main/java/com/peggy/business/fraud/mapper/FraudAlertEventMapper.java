package com.peggy.business.fraud.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.peggy.business.fraud.entity.FraudAlertEvent;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface FraudAlertEventMapper extends BaseMapper<FraudAlertEvent> {
}
