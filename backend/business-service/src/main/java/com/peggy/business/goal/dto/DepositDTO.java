package com.peggy.business.goal.dto;

import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Data transfer object for {@code Deposit} entity.
 */
@Data
public class DepositDTO {

	private Long id;
	private Long userId;

	@NotNull
	private Long pocketId;

	@NotNull
	private BigDecimal principal;

	private BigDecimal interestRate;
	private LocalDateTime startDate;
	private LocalDateTime endDate;
}
