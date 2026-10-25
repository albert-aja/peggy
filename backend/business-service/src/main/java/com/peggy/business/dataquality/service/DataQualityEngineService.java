package com.peggy.business.dataquality.service;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.peggy.business.dataquality.dto.DataQualityCheckRunDTO;
import com.peggy.business.dataquality.dto.ExternalDataHealthDTO;

import java.util.List;

/**
 * Orchestrates deterministic check executions, check run telemetry, and periodic background audits.
 */
public interface DataQualityEngineService {

	/**
	 * Executes requested quality check or all checkers across the target scope.
	 */
	DataQualityCheckRunDTO executeCheck(String checkCode, String scopeType, Long scopeId, Long userId, String triggeredBy);

	/**
	 * Paginated query for check execution history.
	 */
	Page<DataQualityCheckRunDTO> queryCheckRuns(String checkCode, String status, int page, int size);

	/**
	 * Check execution record by ID.
	 */
	DataQualityCheckRunDTO getCheckRun(Long runId);

	/**
	 * Retrieves external data feed freshness diagnostics.
	 */
	List<ExternalDataHealthDTO> getExternalDataHealth();
}
