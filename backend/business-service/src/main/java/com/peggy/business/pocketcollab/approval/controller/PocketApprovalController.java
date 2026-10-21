package com.peggy.business.pocketcollab.approval.controller;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.business.pocketcollab.approval.entity.PocketApproval;
import com.peggy.business.pocketcollab.approval.service.PocketApprovalService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/pocket-approvals")
@RequiredArgsConstructor
public class PocketApprovalController {
	private final PocketApprovalService approvalService;

	@GetMapping
	public BaseResponse<List<PocketApproval>> list(@RequestParam(required = false) Long pocketId) {
		LambdaQueryWrapper<PocketApproval> query = new LambdaQueryWrapper<>();
		if (pocketId != null) query.eq(PocketApproval::getPocketId, pocketId);
		return BaseResponse.ok(approvalService.list(query));
	}

	@PostMapping
	public BaseResponse<PocketApproval> create(@RequestBody PocketApproval approval) {
		approvalService.save(approval);
		return BaseResponse.ok(approval);
	}
}
