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
public class MoneyAvailabilityDTO {

	private BigDecimal totalEligibleCash;
	private BigDecimal totalReservedSavings;
	private BigDecimal totalReservedBillEnvelopes;
	private BigDecimal totalUpcomingBills;
	private BigDecimal overlappingDeduplicationAmount;
	private BigDecimal netCommittedBills;
	private BigDecimal totalDebtObligations;
	private BigDecimal safeToSpend;
	private BigDecimal safeDailySpendRate;
	private Integer daysInHorizon;
	private List<AvailabilityDeductionItemDTO> deductions;
	private Boolean isNegativeRisk;
}
