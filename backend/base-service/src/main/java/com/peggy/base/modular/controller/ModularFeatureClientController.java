package com.peggy.base.modular.controller;

import com.peggy.base.modular.dto.AppModuleDTO;
import com.peggy.base.modular.dto.ModuleToggleRequest;
import com.peggy.base.modular.service.ModularFeatureService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping({"/api/v1/modules", "/api/modules"})
@RequiredArgsConstructor
public class ModularFeatureClientController {

	private final ModularFeatureService modularFeatureService;

	@GetMapping
	public BaseResponse<List<AppModuleDTO>> getModuleCatalog(
			@RequestParam(required = false) String userId,
			@RequestParam(required = false, defaultValue = "ALL") String platform,
			@RequestParam(required = false, defaultValue = "1.0.0") String version) {
		return BaseResponse.ok(modularFeatureService.getModuleCatalog(userId, platform, version));
	}

	@GetMapping("/preferences")
	public BaseResponse<Map<String, Boolean>> getUserPreferences(
			@RequestParam String userId) {
		return BaseResponse.ok(modularFeatureService.getUserPreferences(userId));
	}

	@PutMapping("/{moduleKey}/toggle")
	public BaseResponse<Boolean> toggleModule(
			@PathVariable String moduleKey,
			@RequestParam(required = false, defaultValue = "default_user") String userId,
			@RequestBody ModuleToggleRequest request) {
		boolean enabled = request != null && Boolean.TRUE.equals(request.getEnabled());
		boolean result = modularFeatureService.toggleUserModule(userId, moduleKey, enabled);
		return BaseResponse.ok(result);
	}
}
