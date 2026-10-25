package com.peggy.base.auth.controller;

import com.peggy.base.auth.dto.*;
import com.peggy.base.auth.service.RbacMatrixService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

/**
 * Controller exposing endpoints for the Granular RBAC Permissions Matrix.
 */
@RestController
@RequestMapping("/api/auth/rbac")
@RequiredArgsConstructor
public class RbacMatrixController {

	private final RbacMatrixService rbacMatrixService;

	@GetMapping("/matrix")
	public BaseResponse<RbacMatrixDTO> getMatrix() {
		return BaseResponse.ok(rbacMatrixService.getMatrix());
	}

	@PostMapping("/toggle")
	public BaseResponse<Map<String, Object>> toggleGrant(@Valid @RequestBody RbacToggleRequest request) {
		return BaseResponse.ok(rbacMatrixService.toggleGrant(request));
	}

	@PostMapping("/bulk")
	public BaseResponse<Map<String, Object>> bulkAssign(@Valid @RequestBody RbacBulkAssignRequest request) {
		return BaseResponse.ok(rbacMatrixService.bulkAssign(request));
	}

	@PostMapping("/simulate")
	public BaseResponse<RbacSimulationResult> simulate(@RequestBody RbacSimulationRequest request) {
		return BaseResponse.ok(rbacMatrixService.simulate(request));
	}

	@PostMapping("/presets")
	public BaseResponse<Map<String, Object>> applyPreset(@Valid @RequestBody RbacPresetRequest request) {
		return BaseResponse.ok(rbacMatrixService.applyPreset(request));
	}

	@PostMapping("/seed")
	public BaseResponse<Map<String, Object>> seedDefaults() {
		return BaseResponse.ok(rbacMatrixService.seedDefaultsIfEmpty());
	}
}
