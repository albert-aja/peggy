package com.peggy.business.transaction.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.ArrayList;
import java.util.List;

/**
 * Request payload containing a bounded batch of synchronization operations.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class TransactionBatchSyncRequest {

	@NotNull
	@Valid
	@Builder.Default
	private List<TransactionSyncOperationDTO> operations = new ArrayList<>();
}
