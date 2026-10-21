package com.peggy.business.availability.dto;

import jakarta.validation.constraints.NotNull;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class AffordabilityCheckRequestDTO {

	@NotNull(message = "Amount is required")
	private BigDecimal amount;

	private Long pocketId;
}
