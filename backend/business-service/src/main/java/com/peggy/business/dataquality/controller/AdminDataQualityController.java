package com.peggy.business.dataquality.controller;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.peggy.business.dataquality.dto.*;
import com.peggy.business.dataquality.service.DataQualityEngineService;
import com.peggy.business.dataquality.service.DataQualityRegistryService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Administrative endpoints for Peggy Data Quality Center: system integrity overview,
 * issue remediation lifecycle, check run triggering, and external provider freshness monitoring.
 */
@RestController
@RequestMapping({"/api/v1/admin/data-quality", "/api/admin/data-quality"})
@RequiredArgsConstructor
public class AdminDataQualityController {

	private final DataQualityRegistryService registryService;
	private final DataQualityEngineService engineService;

	@GetMapping("/summary")
	public BaseResponse<DataQualitySummaryDTO> getSummary() {
		return BaseResponse.ok(registryService.getSummary(null, true));
	}

	@GetMapping("/issues")
	public BaseResponse<Page<DataQualityIssueDTO>> listIssues(
			@RequestParam(required = false) Long userId,
			@RequestParam(required = false) String scopeType,
			@RequestParam(required = false) Long scopeId,
			@RequestParam(required = false) String severity,
			@RequestParam(required = false) String status,
			@RequestParam(required = false) String issueCode,
			@RequestParam(required = false) String query,
			@RequestParam(defaultValue = "1") int page,
			@RequestParam(defaultValue = "20") int size) {
		return BaseResponse.ok(registryService.queryIssues(
				userId, scopeType, scopeId, severity, status, issueCode, query, page, size, true));
	}

	@GetMapping("/issues/{issueId}")
	public BaseResponse<DataQualityIssueDTO> getIssue(@PathVariable Long issueId) {
		return BaseResponse.ok(registryService.getIssueDetail(issueId, null, true));
	}

	@PostMapping("/issues/{issueId}/acknowledge")
	public BaseResponse<DataQualityIssueDTO> acknowledge(
			@PathVariable Long issueId,
			@RequestBody(required = false) IssueLifecycleActionDTO dto) {
		String note = dto != null ? dto.getNote() : "Acknowledged by Administrator";
		return BaseResponse.ok(registryService.acknowledgeIssue(issueId, "ADMIN", note, null, true));
	}

	@PostMapping("/issues/{issueId}/resolve")
	public BaseResponse<DataQualityIssueDTO> resolve(
			@PathVariable Long issueId,
			@RequestBody(required = false) IssueLifecycleActionDTO dto) {
		String note = dto != null ? dto.getNote() : "Resolved by Administrator";
		return BaseResponse.ok(registryService.resolveIssue(issueId, "ADMIN", note, null, true));
	}

	@PostMapping("/issues/{issueId}/dismiss")
	public BaseResponse<DataQualityIssueDTO> dismiss(
			@PathVariable Long issueId,
			@RequestBody(required = false) IssueLifecycleActionDTO dto) {
		String note = dto != null ? dto.getNote() : "Dismissed by Administrator";
		return BaseResponse.ok(registryService.dismissIssue(issueId, "ADMIN", note, null, true));
	}

	@GetMapping("/check-runs")
	public BaseResponse<Page<DataQualityCheckRunDTO>> listCheckRuns(
			@RequestParam(required = false) String checkCode,
			@RequestParam(required = false) String status,
			@RequestParam(defaultValue = "1") int page,
			@RequestParam(defaultValue = "20") int size) {
		return BaseResponse.ok(engineService.queryCheckRuns(checkCode, status, page, size));
	}

	@GetMapping("/check-runs/{runId}")
	public BaseResponse<DataQualityCheckRunDTO> getCheckRun(@PathVariable Long runId) {
		return BaseResponse.ok(engineService.getCheckRun(runId));
	}

	@PostMapping("/checks/{checkCode}/run")
	public BaseResponse<DataQualityCheckRunDTO> runCheck(
			@PathVariable String checkCode,
			@RequestBody(required = false) RunCheckRequestDTO request) {
		String scopeType = request != null && request.getScopeType() != null ? request.getScopeType() : "SYSTEM";
		Long scopeId = request != null ? request.getScopeId() : null;
		DataQualityCheckRunDTO run = engineService.executeCheck(
				checkCode, scopeType, scopeId, null, "ADMIN");
		return BaseResponse.ok(run);
	}

	@GetMapping("/external-data-health")
	public BaseResponse<List<ExternalDataHealthDTO>> getExternalDataHealth() {
		return BaseResponse.ok(engineService.getExternalDataHealth());
	}
}
