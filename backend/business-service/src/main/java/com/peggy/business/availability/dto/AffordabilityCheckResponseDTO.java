package com.peggy.business.availability.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.util.List;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class AffordabilityCheckResponseDTO {

	private Boolean canAffordSafely;
	private BigDecimal requestedAmount;
	private BigDecimal currentSafeToSpend;
	private BigDecimal remainingSafeToSpend;
	private String level; // SAFE, CAUTION, WARNING
	private String message;
	private List<String> warnings;
}
