package com.peggy.business.dataquality.controller;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.peggy.business.dataquality.dto.DataQualityCheckRunDTO;
import com.peggy.business.dataquality.dto.DataQualityIssueDTO;
import com.peggy.business.dataquality.dto.DataQualitySummaryDTO;
import com.peggy.business.dataquality.dto.IssueLifecycleActionDTO;
import com.peggy.business.dataquality.service.DataQualityEngineService;
import com.peggy.business.dataquality.service.DataQualityRegistryService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

/**
 * Mobile user-facing endpoints for financial data quality insights, issue review, and on-demand check runs.
 */
@RestController
@RequestMapping({"/api/v1/me/data-quality", "/api/data-quality"})
@RequiredArgsConstructor
public class DataQualityUserController {

	private final DataQualityRegistryService registryService;
	private final DataQualityEngineService engineService;

	@GetMapping("/summary")
	public BaseResponse<DataQualitySummaryDTO> getSummary(
			@RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId) {
		return BaseResponse.ok(registryService.getSummary(userId, false));
	}

	@GetMapping("/issues")
	public BaseResponse<Page<DataQualityIssueDTO>> listIssues(
			@RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId,
			@RequestParam(required = false) String scopeType,
			@RequestParam(required = false) Long scopeId,
			@RequestParam(required = false) String severity,
			@RequestParam(required = false) String status,
			@RequestParam(required = false) String issueCode,
			@RequestParam(required = false) String query,
			@RequestParam(defaultValue = "1") int page,
			@RequestParam(defaultValue = "20") int size) {
		return BaseResponse.ok(registryService.queryIssues(
				userId, scopeType, scopeId, severity, status, issueCode, query, page, size, false));
	}

	@GetMapping("/issues/{issueId}")
	public BaseResponse<DataQualityIssueDTO> getIssue(
			@RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId,
			@PathVariable Long issueId) {
		return BaseResponse.ok(registryService.getIssueDetail(issueId, userId, false));
	}

	@PostMapping("/issues/{issueId}/acknowledge")
	public BaseResponse<DataQualityIssueDTO> acknowledge(
			@RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId,
			@PathVariable Long issueId,
			@RequestBody(required = false) IssueLifecycleActionDTO dto) {
		String note = dto != null ? dto.getNote() : "Acknowledged by user";
		return BaseResponse.ok(registryService.acknowledgeIssue(issueId, "USER_" + userId, note, userId, false));
	}

	@PostMapping("/issues/{issueId}/dismiss")
	public BaseResponse<DataQualityIssueDTO> dismiss(
			@RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId,
			@PathVariable Long issueId,
			@RequestBody(required = false) IssueLifecycleActionDTO dto) {
		String note = dto != null ? dto.getNote() : "Dismissed by user";
		return BaseResponse.ok(registryService.dismissIssue(issueId, "USER_" + userId, note, userId, false));
	}

	@PostMapping("/checks/{checkCode}/run")
	public BaseResponse<DataQualityCheckRunDTO> runUserCheck(
			@RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId,
			@PathVariable String checkCode,
			@RequestParam(required = false) Long pocketId) {
		String scopeType = pocketId != null ? "POCKET" : "USER";
		DataQualityCheckRunDTO run = engineService.executeCheck(
				checkCode, scopeType, pocketId, userId, "USER_" + userId);
		return BaseResponse.ok(run);
	}
}
