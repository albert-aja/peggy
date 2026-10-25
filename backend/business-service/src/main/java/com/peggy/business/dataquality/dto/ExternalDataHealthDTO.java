package com.peggy.business.dataquality.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ExternalDataHealthDTO {

	private String providerName;
	private String category; // FX_RATES, COMMODITY_PRICES
	private String status;   // FRESH, STALE, WARNING, EMPTY
	private LocalDateTime lastSuccessfulIngestion;
	private String latestEffectiveDate;
	private Double thresholdHours;
	private Double actualAgeHours;
	private Long recordCount;
	private String notes;
}
