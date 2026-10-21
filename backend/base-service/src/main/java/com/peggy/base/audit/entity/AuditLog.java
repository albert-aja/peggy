package com.peggy.base.audit.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.base.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

@Data
@EqualsAndHashCode(callSuper = true)
@TableName("audit_logs")
public class AuditLog extends BaseEntity {

	private Long actorId;
	private String actorType;
	private String action;
	private String entityType;
	private Long entityId;
	private String details;
	private String ipAddress;
}
