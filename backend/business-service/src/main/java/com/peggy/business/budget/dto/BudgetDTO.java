package com.peggy.business.budget.dto;

import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Data transfer object for {@code Budget} entity.
 */
@Data
public class BudgetDTO {

	private Long id;
	private Long userId;

	@NotNull
	private Long categoryId;

	@NotNull
	private BigDecimal amount;

	private String period;
	private LocalDateTime startDate;
	private LocalDateTime endDate;
}
