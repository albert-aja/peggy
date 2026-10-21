package com.peggy.business.notification.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.time.LocalDateTime;

/**
 * FCM device registration token associated with a user for push notifications.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("user_device_tokens")
public class UserDeviceToken extends BaseEntity {

	private Long userId;
	private String token;
	private String deviceType;
	private String deviceName;
	private LocalDateTime lastUsedAt;
}
