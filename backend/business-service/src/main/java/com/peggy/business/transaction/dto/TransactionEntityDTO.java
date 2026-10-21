package com.peggy.business.transaction.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

/**
 * Data transfer object for {@code TransactionEntity} (transaction counterparty).
 */
@Data
public class TransactionEntityDTO {

	private Long id;
	private Long userId;

	@NotBlank
	private String name;

	private String normalizedName;
}
