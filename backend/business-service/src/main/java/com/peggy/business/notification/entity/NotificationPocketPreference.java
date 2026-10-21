package com.peggy.business.notification.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * Pocket-specific notification mute and filter preferences per user.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("notification_pocket_preferences")
public class NotificationPocketPreference extends BaseEntity {

	private Long userId;
	private Long pocketId;
	private Boolean isMuted;
	private Boolean muteChat;
	private Boolean muteTransactions;
}
