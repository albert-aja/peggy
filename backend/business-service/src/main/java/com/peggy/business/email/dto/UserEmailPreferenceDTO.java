package com.peggy.business.email.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class UserEmailPreferenceDTO {

	private Long userId;
	private String email;
	private Boolean monthlyDigestEnabled;
	private Boolean budgetAlertsEnabled;
	private Boolean billRemindersEnabled;
	private String preferredCurrency;
	private LocalDateTime lastDigestSentAt;
}
