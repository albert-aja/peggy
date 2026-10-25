package com.peggy.base.featureflag.controller;

import com.peggy.base.featureflag.dto.ClientEvaluationResponse;
import com.peggy.base.featureflag.service.FeatureFlagService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping({"/api/v1/feature-flags", "/api/feature-flags"})
@RequiredArgsConstructor
public class FeatureFlagClientController {

	private final FeatureFlagService featureFlagService;

	@GetMapping("/active")
	public BaseResponse<ClientEvaluationResponse> getActiveFlags(
			@RequestParam(required = false) String userId,
			@RequestParam(required = false, defaultValue = "ALL") String platform,
			@RequestParam(required = false, defaultValue = "1.0.0") String version,
			@RequestParam(required = false, defaultValue = "false") Boolean isPro) {
		return BaseResponse.ok(featureFlagService.evaluateForClient(userId, platform, version, isPro));
	}

	@GetMapping("/evaluate")
	public BaseResponse<ClientEvaluationResponse> evaluate(
			@RequestParam(required = false) String userId,
			@RequestParam(required = false, defaultValue = "ALL") String platform,
			@RequestParam(required = false, defaultValue = "1.0.0") String version,
			@RequestParam(required = false, defaultValue = "false") Boolean isPro) {
		return BaseResponse.ok(featureFlagService.evaluateForClient(userId, platform, version, isPro));
	}
}
