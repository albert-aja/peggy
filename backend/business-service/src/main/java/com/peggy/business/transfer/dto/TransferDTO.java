package com.peggy.business.transfer.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Data transfer object for {@code Transfer} entity.
 */
@Data
public class TransferDTO {

	private Long id;
	private Long userId;

	@NotNull(message = "fromPocketId is required")
	private Long fromPocketId;

	@NotNull(message = "toPocketId is required")
	private Long toPocketId;

	@NotNull(message = "amount is required")
	@Positive(message = "amount must be greater than 0")
	private BigDecimal amount;

	private String description;
	private LocalDateTime createTime;
	private LocalDateTime updateTime;
}
