package com.peggy.business.fraud.controller;

import com.peggy.business.fraud.dto.FraudAlertUploadRequest;
import com.peggy.business.fraud.dto.FraudAlertUploadResponse;
import com.peggy.business.fraud.dto.FraudVerdictDTO;
import com.peggy.business.fraud.service.FraudReviewService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDateTime;
import java.util.List;

/**
 * Mobile-facing endpoints: a device uploads the behavioural alerts it raised locally and polls for
 * administrator verdicts on its own alerts. Identity comes from the gateway-trusted X-User-Id header,
 * so a user can only ever upload to, and read back from, their own alert set.
 */
@RestController
@RequestMapping({"/api/v1/me/fraud-alerts", "/api/fraud-alerts"})
@RequiredArgsConstructor
public class FraudAlertUserController {

	private final FraudReviewService fraudReviewService;

	@PostMapping
	public BaseResponse<FraudAlertUploadResponse> upload(
			@RequestHeader("X-User-Id") Long userId,
			@RequestBody FraudAlertUploadRequest request) {
		return BaseResponse.ok(fraudReviewService.ingestAlerts(
				userId, request != null ? request.getAlerts() : null));
	}

	@GetMapping("/verdicts")
	public BaseResponse<List<FraudVerdictDTO>> verdicts(
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam(required = false)
			@DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) LocalDateTime since) {
		return BaseResponse.ok(fraudReviewService.getVerdicts(userId, since));
	}
}
