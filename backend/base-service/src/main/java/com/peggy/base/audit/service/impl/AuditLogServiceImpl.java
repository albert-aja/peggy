package com.peggy.base.audit.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.base.audit.entity.AuditLog;
import com.peggy.base.audit.mapper.AuditLogMapper;
import com.peggy.base.audit.service.AuditLogService;
import org.springframework.stereotype.Service;

@Service
public class AuditLogServiceImpl extends ServiceImpl<AuditLogMapper, AuditLog> implements AuditLogService {

	@Override
	public void record(Long actorId, String actorType, String action, String entityType, Long entityId, String details, String ipAddress) {
		AuditLog log = new AuditLog();
		log.setActorId(actorId);
		log.setActorType(actorType);
		log.setAction(action);
		log.setEntityType(entityType);
		log.setEntityId(entityId);
		log.setDetails(details);
		log.setIpAddress(ipAddress);
		save(log);
	}
}
