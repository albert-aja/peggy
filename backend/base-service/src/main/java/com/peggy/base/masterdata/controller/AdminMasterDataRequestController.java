package com.peggy.base.masterdata.controller;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.peggy.base.common.exception.BusinessException;
import com.peggy.base.masterdata.dto.AdminReviewRequestDTO;
import com.peggy.base.masterdata.dto.MasterDataRequestDTO;
import com.peggy.base.masterdata.dto.MasterDataRequestDetailDTO;
import com.peggy.base.masterdata.service.MasterDataRequestService;
import com.peggy.base.masterdata.service.PendingPocketIntentService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping({"/api/v1/admin/masterdata/requests", "/api/admin/masterdata/requests"})
@RequiredArgsConstructor
public class AdminMasterDataRequestController {

	private final MasterDataRequestService masterDataRequestService;
	private final PendingPocketIntentService pendingPocketIntentService;

	@GetMapping
	public BaseResponse<Page<MasterDataRequestDTO>> listRequests(
			@RequestParam(defaultValue = "1") long page,
			@RequestParam(defaultValue = "20") long size,
			@RequestParam(required = false) String status,
			@RequestParam(required = false) String category,
			@RequestParam(required = false) String countryCode,
			@RequestParam(required = false) String search) {

		Page<MasterDataRequestDTO> result = masterDataRequestService.adminPageRequests(
				page, size, status, category, countryCode, search
		);
		return BaseResponse.ok(result);
	}

	@GetMapping("/{id}")
	public BaseResponse<MasterDataRequestDetailDTO> getDetail(@PathVariable String id) {
		return BaseResponse.ok(masterDataRequestService.adminGetDetail(id));
	}

	@PostMapping("/{id}/approve")
	public BaseResponse<MasterDataRequestDetailDTO> approve(
			@RequestHeader(value = "X-User-Id", required = false) String headerAdminId,
			@PathVariable String id,
			@RequestBody(required = false) AdminReviewRequestDTO dto) {

		String reviewerId = resolveAdminId(headerAdminId);
		return BaseResponse.ok(masterDataRequestService.adminApprove(reviewerId, id, dto));
	}

	@PostMapping("/{id}/reject")
	public BaseResponse<MasterDataRequestDetailDTO> reject(
			@RequestHeader(value = "X-User-Id", required = false) String headerAdminId,
			@PathVariable String id,
			@RequestBody(required = false) AdminReviewRequestDTO dto) {

		String reviewerId = resolveAdminId(headerAdminId);
		return BaseResponse.ok(masterDataRequestService.adminReject(reviewerId, id, dto));
	}

	@PostMapping("/{id}/alias")
	public BaseResponse<MasterDataRequestDetailDTO> addAlias(
			@RequestHeader(value = "X-User-Id", required = false) String headerAdminId,
			@PathVariable String id,
			@RequestBody AdminReviewRequestDTO dto) {

		if (dto == null || dto.getExistingMerchantId() == null) {
			throw new BusinessException("INVALID_REQUEST", "Existing merchant ID is required for alias mapping");
		}
		String reviewerId = resolveAdminId(headerAdminId);
		return BaseResponse.ok(masterDataRequestService.adminAddAlias(
				reviewerId, id, dto.getExistingMerchantId(), dto.getReviewNotes()
		));
	}

	@PostMapping("/intents/{intentId}/retry")
	public BaseResponse<Boolean> retryIntent(
			@PathVariable String intentId,
			@RequestParam(required = false) Long institutionId) {

		boolean success = pendingPocketIntentService.retryIntent(intentId, institutionId);
		return BaseResponse.ok(success);
	}

	private String resolveAdminId(String headerAdminId) {
		if (headerAdminId != null && !headerAdminId.isBlank()) {
			return headerAdminId.trim();
		}
		Authentication auth = SecurityContextHolder.getContext().getAuthentication();
		if (auth != null && auth.getName() != null && !auth.getName().isBlank() && !"anonymousUser".equals(auth.getName())) {
			return auth.getName();
		}
		return "admin";
	}
}
