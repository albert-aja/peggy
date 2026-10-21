package com.peggy.business.notification.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class BroadcastNotificationRequest {

	@NotBlank(message = "Title is required")
	private String title;

	@NotBlank(message = "Content is required")
	private String content;

	private String category; // SYSTEM, ANNOUNCEMENT, MAINTENANCE, SECURITY

	private String priority; // LOW, NORMAL, HIGH, URGENT

	private String targetAudience; // ALL_USERS, ACTIVE_POCKET_HOLDERS

	private String deepLink;
}
