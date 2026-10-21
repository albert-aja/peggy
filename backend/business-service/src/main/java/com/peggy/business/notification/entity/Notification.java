package com.peggy.business.notification.entity;

import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.time.LocalDateTime;

/**
 * Core notification entity representing a domain event or announcement.
 * Decoupled from recipients to allow single dispatch to multiple users.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("notifications")
public class Notification extends BaseEntity {

	private String notificationType;
	private String category;
	private String priority;
	private String actorType;
	private Long actorId;
	private String referenceType;
	private Long referenceId;
	private String deepLink;
	private String templateKey;
	private String templateParams;
	private String defaultDeliveryMode;
	private String idempotencyKey;

	// Compatibility and recipient-specific projection fields
	@TableField(exist = false)
	private Long userId;

	@TableField(exist = false)
	private String title;

	@TableField(exist = false)
	private String content;

	@TableField(exist = false)
	private Boolean isRead;

	@TableField(exist = false)
	private Boolean isSeen;

	@TableField(exist = false)
	private LocalDateTime seenAt;

	@TableField(exist = false)
	private LocalDateTime readAt;
}
