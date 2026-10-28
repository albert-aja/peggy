package com.peggy.base.modular.controller;

import com.peggy.base.modular.dto.AppModuleDTO;
import com.peggy.base.modular.dto.ModuleAvailabilityRequest;
import com.peggy.base.modular.service.ModularFeatureService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping({"/api/v1/admin/modules", "/api/admin/modules"})
@RequiredArgsConstructor
public class ModularFeatureAdminController {

	private final ModularFeatureService modularFeatureService;

	@GetMapping
	public BaseResponse<List<AppModuleDTO>> getAllModules() {
		return BaseResponse.ok(modularFeatureService.getAllModulesForAdmin());
	}

	@PutMapping("/{moduleKey}/availability")
	public BaseResponse<Boolean> updateAvailability(
			@PathVariable String moduleKey,
			@RequestBody ModuleAvailabilityRequest request) {
		boolean updated = modularFeatureService.updateModuleAvailability(moduleKey, request);
		return BaseResponse.ok(updated);
	}
}
