package com.peggy.business.fraud.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class FraudAlertEventDTO {

	private Long id;
	private Long alertId;
	private String actorId;
	private String action;
	private String previousStatus;
	private String newStatus;
	private String note;
	private LocalDateTime createTime;
}
