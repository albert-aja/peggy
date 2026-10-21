package com.peggy.business.notification.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalTime;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class NotificationPreferenceDTO {

	private String category;
	private String channel;
	private Boolean isEnabled;
	private LocalTime quietHoursStart;
	private LocalTime quietHoursEnd;
}
