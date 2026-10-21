package com.peggy.business.subpocket.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
public class SubpocketDTO {

	private Long id;

	@NotNull(message = "pocketId is required")
	private Long pocketId;

	@NotBlank(message = "label is required")
	private String label;

	private String type;
	private BigDecimal balance;
	private BigDecimal lockedAmount;
	private BigDecimal creditLimit;
	private Long createdBy;
	private LocalDateTime createTime;
	private LocalDateTime updateTime;
}
