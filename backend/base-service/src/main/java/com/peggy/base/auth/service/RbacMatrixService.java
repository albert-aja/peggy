package com.peggy.base.auth.service;

import com.peggy.base.auth.dto.*;

import java.util.Map;

/**
 * Service orchestrating the granular RBAC permissions matrix.
 */
public interface RbacMatrixService {

	/**
	 * Returns the comprehensive permission matrix, active role templates,
	 * granular capabilities, and aggregate telemetry.
	 */
	RbacMatrixDTO getMatrix();

	/**
	 * Toggles a single capability grant on/off for a role template.
	 */
	Map<String, Object> toggleGrant(RbacToggleRequest request);

	/**
	 * Bulk assigns or revokes capability sets for a role template.
	 */
	Map<String, Object> bulkAssign(RbacBulkAssignRequest request);

	/**
	 * Evaluates policy permission simulation against a role.
	 */
	RbacSimulationResult simulate(RbacSimulationRequest request);

	/**
	 * Applies a standardized governance preset to a role template.
	 */
	Map<String, Object> applyPreset(RbacPresetRequest request);

	/**
	 * Idempotently seeds default capabilities and role templates if empty.
	 */
	Map<String, Object> seedDefaultsIfEmpty();
}
