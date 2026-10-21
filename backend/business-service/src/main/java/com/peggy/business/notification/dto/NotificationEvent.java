package com.peggy.business.notification.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;
import java.util.Map;

/**
 * Domain event payload used to dispatch a notification to one or more recipients.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class NotificationEvent {

	private String notificationType;
	private String category;
	private String priority;
	private String actorType;
	private Long actorId;
	private String referenceType;
	private Long referenceId;
	private String deepLink;
	private String templateKey;
	private Map<String, Object> templateParams;
	private String defaultDeliveryMode;
	private String idempotencyKey;

	/**
	 * List of recipient user IDs.
	 */
	private List<Long> recipientUserIds;

	/**
	 * Optional default title/body if no template is registered.
	 */
	private String defaultTitle;
	private String defaultBody;
}
