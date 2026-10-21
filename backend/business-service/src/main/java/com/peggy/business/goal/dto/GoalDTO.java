package com.peggy.business.goal.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Data transfer object for {@code Goal} entity.
 */
@Data
public class GoalDTO {

	private Long id;
	private Long userId;

	@NotBlank
	private String name;

	private BigDecimal targetAmount;
	private BigDecimal currentAmount;
	private LocalDateTime targetDate;
}
