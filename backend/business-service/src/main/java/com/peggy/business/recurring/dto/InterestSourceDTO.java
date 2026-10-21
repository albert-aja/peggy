package com.peggy.business.recurring.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Data transfer object for {@code InterestSource} entity.
 */
@Data
public class InterestSourceDTO {

	private Long id;
	private Long userId;

	@NotNull
	private Long pocketId;

	@NotNull
	private BigDecimal rate;

	@NotBlank
	private String calculationMethod;

	private LocalDateTime nextExecutionAt;
	private Boolean isActive;
}
