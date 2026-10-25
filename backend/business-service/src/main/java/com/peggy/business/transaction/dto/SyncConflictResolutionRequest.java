package com.peggy.business.transaction.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Request payload for submitting a user resolution for an offline sync conflict.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class SyncConflictResolutionRequest {

	@NotBlank
	private String operationId;

	@NotBlank
	private String clientId;

	private Long serverTransactionId;

	@NotBlank
	private String resolutionType; // KEEP_LOCAL, KEEP_SERVER, MERGE_COMPATIBLE, RECREATE_NEW

	@NotNull
	private Integer expectedServerVersion;

	private TransactionSyncOperationDTO localData;
}
