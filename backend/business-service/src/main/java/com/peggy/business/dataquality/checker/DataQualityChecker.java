package com.peggy.business.dataquality.checker;

import com.peggy.business.dataquality.dto.DataQualityFindingDTO;

import java.util.List;

/**
 * Standard contract for deterministic quality check implementations.
 */
public interface DataQualityChecker {

	/**
	 * Unique identifier for this quality checker (e.g., TRANSACTION_QUALITY).
	 */
	String getCheckCode();

	/**
	 * Human-readable purpose of this checker.
	 */
	String getDescription();

	/**
	 * Executes the check across the requested scope and returns any detected findings.
	 *
	 * @param scopeType Scope: 'USER', 'POCKET', 'SYSTEM'
	 * @param scopeId   Optional ID of specific Pocket or entity
	 * @param userId    Optional User ID filter
	 * @return List of newly detected findings
	 */
	List<DataQualityFindingDTO> runCheck(String scopeType, Long scopeId, Long userId);
}
