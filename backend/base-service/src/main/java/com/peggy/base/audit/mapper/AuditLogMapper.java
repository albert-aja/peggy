package com.peggy.base.audit.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.peggy.base.audit.entity.AuditLog;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface AuditLogMapper extends BaseMapper<AuditLog> {
}
