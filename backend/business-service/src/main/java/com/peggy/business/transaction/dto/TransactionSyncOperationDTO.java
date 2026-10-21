package com.peggy.business.transaction.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Single synchronization operation from mobile outbox queue.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class TransactionSyncOperationDTO {

	@NotBlank
	private String operationId;

	@NotBlank
	private String type; // CREATE, UPDATE, DELETE

	@NotBlank
	private String clientId;

	private Long serverTransactionId;
	private Long pocketId;
	private BigDecimal amount;
	private String transactionType; // income, expense, transfer
	private String status;
	private String category;
	private Long categoryId;
	private String merchantName;
	private String description;
	private String metadata;
	private LocalDateTime transactionTime;
	private Integer version;
}
