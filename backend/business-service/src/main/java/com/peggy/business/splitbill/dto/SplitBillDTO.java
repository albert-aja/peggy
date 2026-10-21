package com.peggy.business.splitbill.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Data transfer object for {@code SplitBill} entity.
 */
@Data
public class SplitBillDTO {

	private Long id;
	private Long ownerId;

	@NotNull(message = "totalAmount is required")
	@Positive(message = "totalAmount must be greater than 0")
	private BigDecimal totalAmount;

	private String description;
	private String status;
	private LocalDateTime createTime;
	private LocalDateTime updateTime;
}
