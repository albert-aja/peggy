package com.peggy.business.sync.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.ArrayList;
import java.util.List;

/**
 * Response payload returning aggregated ingestion statistics and per-operation statuses.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class BulkBatchSyncResponse {

	private String batchId;
	private Integer totalOperations;
	private Integer syncedCount;
	private Integer failedCount;
	private Integer conflictCount;
	private Integer duplicateCount;
	private Long processingTimeMs;

	@Builder.Default
	private List<BulkSyncResultDTO> results = new ArrayList<>();
}
