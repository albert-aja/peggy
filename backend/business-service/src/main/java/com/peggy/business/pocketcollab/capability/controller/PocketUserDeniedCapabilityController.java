package com.peggy.business.pocketcollab.capability.controller;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.business.pocketcollab.capability.entity.PocketUserDeniedCapability;
import com.peggy.business.pocketcollab.capability.service.PocketUserDeniedCapabilityService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/pocket-user-denied-capabilities")
@RequiredArgsConstructor
public class PocketUserDeniedCapabilityController {
	private final PocketUserDeniedCapabilityService capabilityService;

	@GetMapping
	public BaseResponse<List<PocketUserDeniedCapability>> list(
			@RequestParam(required = false) Long pocketId,
			@RequestParam(required = false) Long userId) {
		LambdaQueryWrapper<PocketUserDeniedCapability> query = new LambdaQueryWrapper<>();
		if (pocketId != null) query.eq(PocketUserDeniedCapability::getPocketId, pocketId);
		if (userId != null) query.eq(PocketUserDeniedCapability::getUserId, userId);
		return BaseResponse.ok(capabilityService.list(query));
	}
}
