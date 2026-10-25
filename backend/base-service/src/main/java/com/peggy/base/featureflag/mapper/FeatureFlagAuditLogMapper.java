package com.peggy.base.featureflag.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.peggy.base.featureflag.entity.FeatureFlagAuditLog;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface FeatureFlagAuditLogMapper extends BaseMapper<FeatureFlagAuditLog> {
}
