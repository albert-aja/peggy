package com.peggy.business.fraud.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class FraudAlertDTO {

	private Long id;
	private Long userId;
	private String clientAlertId;
	private String transactionRef;
	private String title;
	private BigDecimal amount;
	private String riskLevel;
	private Integer riskScore;
	private List<FraudSignalDTO> signals;
	private List<String> reasons;
	private LocalDateTime detectedAt;
	private String reviewStatus;
	private String reviewedBy;
	private LocalDateTime reviewedAt;
	private String reviewNote;
	private LocalDateTime createTime;

	/** Populated only on the detail endpoint. */
	private List<FraudAlertEventDTO> events;
}
