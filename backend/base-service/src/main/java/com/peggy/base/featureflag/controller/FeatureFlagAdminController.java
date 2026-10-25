package com.peggy.base.featureflag.controller;

import com.peggy.base.featureflag.dto.*;
import com.peggy.base.featureflag.entity.FeatureFlagAuditLog;
import com.peggy.base.featureflag.service.FeatureFlagService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.security.Principal;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping({"/api/v1/admin/feature-flags", "/api/admin/feature-flags"})
@RequiredArgsConstructor
public class FeatureFlagAdminController {

	private final FeatureFlagService featureFlagService;

	@GetMapping
	public BaseResponse<List<FeatureFlagDTO>> listFlags(
			@RequestParam(required = false) String category,
			@RequestParam(required = false) String search) {
		return BaseResponse.ok(featureFlagService.listAllFlags(category, search));
	}

	@GetMapping("/stats")
	public BaseResponse<Map<String, Object>> getStats() {
		return BaseResponse.ok(featureFlagService.getSummaryStats());
	}

	@GetMapping("/{id}")
	public BaseResponse<FeatureFlagDTO> getById(@PathVariable Long id) {
		FeatureFlagDTO dto = featureFlagService.getFlagById(id);
		if (dto == null) {
			return BaseResponse.error("Feature flag not found with id: " + id);
		}
		return BaseResponse.ok(dto);
	}

	@PostMapping
	public BaseResponse<FeatureFlagDTO> createFlag(
			@Valid @RequestBody FeatureFlagCreateRequest request,
			Principal principal) {
		String adminUser = principal != null ? principal.getName() : "admin";
		return BaseResponse.ok(featureFlagService.createFlag(request, adminUser));
	}

	@PutMapping("/{id}")
	public BaseResponse<FeatureFlagDTO> updateFlag(
			@PathVariable Long id,
			@Valid @RequestBody FeatureFlagUpdateRequest request,
			Principal principal) {
		String adminUser = principal != null ? principal.getName() : "admin";
		return BaseResponse.ok(featureFlagService.updateFlag(id, request, adminUser));
	}

	@PostMapping("/{id}/toggle")
	public BaseResponse<FeatureFlagDTO> toggleFlag(
			@PathVariable Long id,
			@RequestBody(required = false) FeatureFlagToggleRequest request,
			Principal principal) {
		String adminUser = principal != null ? principal.getName() : "admin";
		FeatureFlagToggleRequest req = request != null ? request : new FeatureFlagToggleRequest();
		return BaseResponse.ok(featureFlagService.toggleFlag(id, req, adminUser));
	}

	@PostMapping("/{id}/rollout")
	public BaseResponse<FeatureFlagDTO> updateRollout(
			@PathVariable Long id,
			@Valid @RequestBody FeatureFlagRolloutRequest request,
			Principal principal) {
		String adminUser = principal != null ? principal.getName() : "admin";
		return BaseResponse.ok(featureFlagService.updateRollout(id, request, adminUser));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Map<String, Object>> deleteFlag(
			@PathVariable Long id,
			Principal principal) {
		String adminUser = principal != null ? principal.getName() : "admin";
		boolean success = featureFlagService.deleteFlag(id, adminUser);
		return BaseResponse.ok(Map.of("deleted", success, "id", id));
	}

	@PostMapping("/simulate")
	public BaseResponse<FeatureFlagSimulationResult> simulate(
			@RequestBody FeatureFlagSimulationRequest request) {
		return BaseResponse.ok(featureFlagService.simulate(request));
	}

	@PostMapping("/seed")
	public BaseResponse<Map<String, Object>> seedDefaults() {
		return BaseResponse.ok(featureFlagService.seedDefaultsIfEmpty());
	}

	@GetMapping("/audit-logs")
	public BaseResponse<List<FeatureFlagAuditLog>> getAuditLogs(
			@RequestParam(required = false) String flagKey,
			@RequestParam(defaultValue = "50") int limit) {
		return BaseResponse.ok(featureFlagService.listAuditLogs(flagKey, limit));
	}
}
