package com.peggy.business.fraud.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

/**
 * Verdict returned to the owning device. Advisory only: the device decides how to present it and
 * nothing in the ledger changes because of it.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class FraudVerdictDTO {

	private String clientAlertId;
	private String reviewStatus;
	private String reviewNote;
	private LocalDateTime reviewedAt;
}
