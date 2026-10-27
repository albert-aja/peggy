package com.peggy.business.fraud.controller;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.fraud.dto.FraudAlertDTO;
import com.peggy.business.fraud.dto.FraudReviewActionDTO;
import com.peggy.business.fraud.dto.FraudReviewSummaryDTO;
import com.peggy.business.fraud.model.FraudReviewAction;
import com.peggy.business.fraud.service.FraudReviewService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * Administrative endpoints for the Behavioral Fraud Review Center: review queue, score breakdowns,
 * and manual verdicts on alerts raised by the on-device FraudDetectionService.
 * <p>
 * Verdicts are advisory. They never move money, block or suspend a user, or change ledger entries.
 */
@RestController
@RequestMapping({"/api/v1/admin/fraud-review", "/api/admin/fraud-review"})
@RequiredArgsConstructor
public class AdminFraudReviewController {

	private final FraudReviewService fraudReviewService;

	@GetMapping("/summary")
	public BaseResponse<FraudReviewSummaryDTO> getSummary() {
		return BaseResponse.ok(fraudReviewService.getSummary());
	}

	@GetMapping("/alerts")
	public BaseResponse<Page<FraudAlertDTO>> listAlerts(
			@RequestParam(required = false) Long userId,
			@RequestParam(required = false) String reviewStatus,
			@RequestParam(required = false) String riskLevel,
			@RequestParam(required = false) Integer minScore,
			@RequestParam(required = false) String query,
			@RequestParam(defaultValue = "risk") String sort,
			@RequestParam(defaultValue = "1") int page,
			@RequestParam(defaultValue = "20") int size) {
		return BaseResponse.ok(fraudReviewService.queryAlerts(
				userId, reviewStatus, riskLevel, minScore, query, sort, page, size));
	}

	@GetMapping("/alerts/{alertId}")
	public BaseResponse<FraudAlertDTO> getAlert(@PathVariable Long alertId) {
		return BaseResponse.ok(fraudReviewService.getAlertDetail(alertId));
	}

	/**
	 * Records a verdict. {@code action} is one of {@code confirm-fraud}, {@code false-positive},
	 * {@code escalate}, {@code reopen}. A non-blank note is required.
	 */
	@PostMapping("/alerts/{alertId}/{action}")
	public BaseResponse<FraudAlertDTO> review(
			@PathVariable Long alertId,
			@PathVariable String action,
			@RequestHeader(value = "X-Admin-User", defaultValue = "ADMIN") String adminUser,
			@Valid @RequestBody(required = false) FraudReviewActionDTO body) {
		FraudReviewAction parsed = FraudReviewAction.fromPathSegment(action)
				.orElseThrow(() -> new BusinessException("UNKNOWN_REVIEW_ACTION",
						"Unknown fraud review action: " + action));
		String note = body != null ? body.getNote() : null;
		return BaseResponse.ok(fraudReviewService.applyReview(alertId, parsed, adminUser, note));
	}
}
