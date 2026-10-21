package com.peggy.business.notification.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.time.LocalTime;

/**
 * User global notification preferences per category and channel.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("notification_preferences")
public class NotificationPreference extends BaseEntity {

	private Long userId;
	private String category;
	private String channel;
	private Boolean isEnabled;
	private LocalTime quietHoursStart;
	private LocalTime quietHoursEnd;
}
