package com.peggy.business.transaction.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Result of a single synchronization operation in the batch.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class TransactionSyncResultDTO {

	private String operationId;
	private String clientId;
	private Long serverTransactionId;
	private String status; // SYNCED, CONFLICT, FAILED, DUPLICATE
	private Integer serverVersion;
	private String message;
	private TransactionDTO currentServerData;
	private String conflictReason;
	private java.util.List<String> conflictingFields;
	private java.util.List<String> allowedResolutions;
}
