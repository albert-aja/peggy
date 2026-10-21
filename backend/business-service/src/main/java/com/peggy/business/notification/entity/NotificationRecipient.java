package com.peggy.business.notification.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.time.LocalDateTime;

/**
 * Recipient-specific state for an in-app notification.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("notification_recipients")
public class NotificationRecipient extends BaseEntity {

	private Long notificationId;
	private Long recipientUserId;
	private String renderedTitle;
	private String renderedBody;
	private Boolean isSeen;
	private LocalDateTime seenAt;
	private Boolean isRead;
	private LocalDateTime readAt;
}
