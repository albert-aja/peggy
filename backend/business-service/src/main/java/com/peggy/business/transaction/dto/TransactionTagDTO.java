package com.peggy.business.transaction.dto;

import jakarta.validation.constraints.NotNull;
import lombok.Data;

/**
 * Data transfer object for {@code TransactionTag} entity.
 */
@Data
public class TransactionTagDTO {

	private Long id;

	@NotNull
	private Long transactionId;

	@NotNull
	private Long tagId;
}
