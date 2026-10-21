package com.peggy.base.audit.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.base.audit.entity.AuditLog;

public interface AuditLogService extends IService<AuditLog> {
	void record(Long actorId, String actorType, String action, String entityType, Long entityId, String details, String ipAddress);
}
