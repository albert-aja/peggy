package com.peggy.business.notification.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

/**
 * Data transfer object for in-app notification responses and legacy payloads.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class NotificationDTO {

	private Long id;
	private Long userId;

	@NotBlank(message = "title is required")
	private String title;

	private String content;
	private Boolean isRead;
	private Boolean isSeen;
	private LocalDateTime seenAt;
	private LocalDateTime readAt;

	private String notificationType;
	private String category;
	private String priority;
	private String referenceType;
	private Long referenceId;
	private String deepLink;

	private LocalDateTime createTime;
	private LocalDateTime updateTime;
}
