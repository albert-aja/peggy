package com.peggy.business.transaction.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.ArrayList;
import java.util.List;

/**
 * Response payload containing the results of each synchronization operation.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class TransactionBatchSyncResponse {

	@Builder.Default
	private List<TransactionSyncResultDTO> results = new ArrayList<>();
}
