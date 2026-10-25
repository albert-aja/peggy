package com.peggy.business.sync.service;

import com.peggy.business.sync.dto.BulkBatchSyncRequest;
import com.peggy.business.sync.dto.BulkBatchSyncResponse;

/**
 * High-performance bulk batch ingestion service contract.
 * Ingests bulk array mutations in a single atomic database transaction,
 * aggregating pocket balance impacts and invalidations to achieve 10x throughput.
 */
public interface BulkSyncBatchService {

	/**
	 * Ingests a bulk array of mutations for a user within a single transactional boundary.
	 *
	 * @param userId  The authenticated user ID
	 * @param request The bulk batch request payload containing mutations
	 * @return Telemetry-rich batch synchronization response
	 */
	BulkBatchSyncResponse processBatch(Long userId, BulkBatchSyncRequest request);
}
