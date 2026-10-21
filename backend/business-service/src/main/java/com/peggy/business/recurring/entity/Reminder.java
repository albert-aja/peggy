package com.peggy.business.recurring.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.time.LocalDateTime;

/**
 * A scheduled reminder tied to a transaction or recurring rule.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("reminders")
public class Reminder extends BaseEntity {

	private Long userId;
	private String referenceType;
	private Long referenceId;
	private LocalDateTime remindAt;
	private Boolean isTriggered;
}
