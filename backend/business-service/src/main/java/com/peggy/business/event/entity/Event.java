package com.peggy.business.event.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * Event detected by analytics/rules (e.g. anomaly, spike, pattern).
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("events")
public class Event extends BaseEntity {

	private Long userId;
	private String type;
	private Long referenceId;
	private String metadata;
}
