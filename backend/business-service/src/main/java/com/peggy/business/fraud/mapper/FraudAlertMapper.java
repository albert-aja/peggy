package com.peggy.business.fraud.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.peggy.business.fraud.entity.FraudAlert;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface FraudAlertMapper extends BaseMapper<FraudAlert> {
}
