package com.peggy.business.notification.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class NotificationPocketPreferenceDTO {

	private Long pocketId;
	private Boolean isMuted;
	private Boolean muteChat;
	private Boolean muteTransactions;
}
