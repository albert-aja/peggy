package com.peggy.business.fraud.service;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.peggy.business.fraud.dto.FraudAlertDTO;
import com.peggy.business.fraud.dto.FraudAlertUploadItemDTO;
import com.peggy.business.fraud.dto.FraudAlertUploadResponse;
import com.peggy.business.fraud.dto.FraudReviewSummaryDTO;
import com.peggy.business.fraud.dto.FraudVerdictDTO;
import com.peggy.business.fraud.model.FraudReviewAction;

import java.time.LocalDateTime;
import java.util.List;

/**
 * Behavioral Fraud Review Center: ingests device-detected alerts and lets administrators review them.
 * Reviews are advisory records only - they never move money, block a user, or alter ledger entries.
 */
public interface FraudReviewService {

	int MAX_UPLOAD_BATCH = 50;
	int MAX_NOTE_LENGTH = 500;

	/**
	 * Idempotently stores alerts uploaded by one user's device. Invalid items are rejected
	 * individually and never fail the whole batch.
	 */
	FraudAlertUploadResponse ingestAlerts(Long userId, List<FraudAlertUploadItemDTO> items);

	/** Review outcomes for the user's own alerts changed after {@code since} (null = all). */
	List<FraudVerdictDTO> getVerdicts(Long userId, LocalDateTime since);

	Page<FraudAlertDTO> queryAlerts(Long userId, String reviewStatus, String riskLevel, Integer minScore,
			String query, String sort, int page, int size);

	FraudAlertDTO getAlertDetail(Long alertId);

	FraudReviewSummaryDTO getSummary();

	/** Applies an administrator verdict. A note is mandatory so every decision is auditable. */
	FraudAlertDTO applyReview(Long alertId, FraudReviewAction action, String actorId, String note);
}
