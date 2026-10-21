package com.peggy.business.availability.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class AvailabilityDeductionItemDTO {

	private String id;
	private String title;
	private String type; // BILL, SAVINGS, GOAL, DEBT
	private BigDecimal grossAmount;
	private BigDecimal coveredByEnvelopeAmount;
	private BigDecimal effectiveDeduction;
	private String pocketName;
	private String note;
}
