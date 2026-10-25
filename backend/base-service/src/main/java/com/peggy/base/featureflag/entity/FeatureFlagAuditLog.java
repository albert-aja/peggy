package com.peggy.base.featureflag.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.base.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * Historical audit log recording adjustments to feature flags and remote configs.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("feature_flag_audit_logs")
public class FeatureFlagAuditLog extends BaseEntity {

	private String flagKey;
	private String action;
	private String changedBy;
	private String oldValue;
	private String newValue;
	private String reason;
}
