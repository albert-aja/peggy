package com.peggy.business.dataquality.service;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.dataquality.dto.DataQualityFindingDTO;
import com.peggy.business.dataquality.dto.DataQualityIssueDTO;
import com.peggy.business.dataquality.dto.DataQualitySummaryDTO;
import com.peggy.business.dataquality.entity.DataQualityIssue;

import java.util.List;

/**
 * Service contract for managing data quality issue persistence, deduplication,
 * lifecycle state changes, and audit event logs.
 */
public interface DataQualityRegistryService extends IService<DataQualityIssue> {

	/**
	 * Atomically persists or updates a quality finding using deduplication_key.
	 */
	DataQualityIssue registerFinding(DataQualityFindingDTO finding);

	/**
	 * Transition issue state to ACKNOWLEDGED.
	 */
	DataQualityIssueDTO acknowledgeIssue(Long issueId, String actorId, String note, Long requestingUserId, boolean isAdmin);

	/**
	 * Transition issue state to RESOLVED.
	 */
	DataQualityIssueDTO resolveIssue(Long issueId, String actorId, String note, Long requestingUserId, boolean isAdmin);

	/**
	 * Transition issue state to DISMISSED.
	 */
	DataQualityIssueDTO dismissIssue(Long issueId, String actorId, String note, Long requestingUserId, boolean isAdmin);

	/**
	 * Retrieve issue by ID with security boundary check and full audit event history.
	 */
	DataQualityIssueDTO getIssueDetail(Long issueId, Long requestingUserId, boolean isAdmin);

	/**
	 * Paginated query for issues matching filters.
	 */
	Page<DataQualityIssueDTO> queryIssues(
			Long userId,
			String scopeType,
			Long scopeId,
			String severity,
			String status,
			String issueCode,
			String query,
			int page,
			int size,
			boolean isAdmin);

	/**
	 * High-level quality metrics and severity breakdown.
	 */
	DataQualitySummaryDTO getSummary(Long userId, boolean isAdmin);
}
