package com.peggy.business.fraud.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * One contribution to a behavioural risk score, e.g. {@code AMOUNT_OUTLIER, +40}.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class FraudSignalDTO {

	private String code;
	private Integer points;
	private String message;
}
