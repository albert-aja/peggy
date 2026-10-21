package com.peggy.business.recurring.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Data transfer object for {@code RecurringRule} entity.
 */
@Data
public class RecurringRuleDTO {

	private Long id;
	private Long userId;

	@NotNull
	private BigDecimal amount;

	@NotBlank
	private String type;

	private Long pocketId;
	private Long categoryId;

	@NotBlank
	private String frequency;

	private Integer interval;
	private LocalDateTime nextExecutionAt;
	private Boolean isActive;
}
