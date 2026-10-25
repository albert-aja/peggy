package com.peggy.business.sync.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Represents a single mutation operation within a bulk synchronization batch.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class BulkSyncOperationDTO {

	@NotBlank
	private String operationId;

	@NotBlank
	private String type; // CREATE, UPDATE, DELETE, VOID, RESTORE

	@NotBlank
	private String clientId;

	@Builder.Default
	private String entityType = "TRANSACTION"; // TRANSACTION, POCKET, etc.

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
