package com.peggy.business.allocation.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
public class AllocationDTO {

	private Long id;

	@NotNull(message = "subpocketId is required")
	private Long subpocketId;

	@NotBlank(message = "name is required")
	private String name;

	private String type;
	private BigDecimal balance;
	private BigDecimal targetAmount;
	private LocalDateTime targetDate;
	private Integer itemOrder;
	private Boolean isLocked;
	private Boolean isArchived;
	private Long createdBy;
	private LocalDateTime createTime;
	private LocalDateTime updateTime;
}
