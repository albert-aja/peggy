package com.peggy.business.fraud.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.EqualsAndHashCode;
import lombok.NoArgsConstructor;

/**
 * Immutable audit record for fraud alert review transitions.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@EqualsAndHashCode(callSuper = true)
@TableName("fraud_alert_events")
public class FraudAlertEvent extends BaseEntity {

	private Long alertId;
	private String actorId;
	private String action;          // RECEIVED, CONFIRM_FRAUD, MARK_FALSE_POSITIVE, ESCALATE, REOPEN
	private String previousStatus;
	private String newStatus;
	private String note;
}
