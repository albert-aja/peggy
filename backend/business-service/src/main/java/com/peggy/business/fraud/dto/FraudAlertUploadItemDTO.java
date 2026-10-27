package com.peggy.business.fraud.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

/**
 * One alert as uploaded by a device. Carries only the scoring outcome and its explanation, never
 * the user's transaction history.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class FraudAlertUploadItemDTO {

	private String clientAlertId;
	private String transactionRef;
	private String title;
	private BigDecimal amount;
	private String riskLevel;
	private Integer riskScore;
	private List<FraudSignalDTO> signals;
	private List<String> reasons;
	private LocalDateTime detectedAt;
}
