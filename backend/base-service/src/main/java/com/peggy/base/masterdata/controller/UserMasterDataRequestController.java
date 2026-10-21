package com.peggy.base.masterdata.controller;

import com.peggy.base.common.exception.BusinessException;
import com.peggy.base.masterdata.dto.*;
import com.peggy.base.masterdata.service.MasterDataRequestService;
import com.peggy.base.masterdata.service.MerchantDuplicateService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * User-facing endpoints for submitting and tracking master data requests.
 */
@RestController
@RequestMapping({"/api/masterdata/requests", "/api/v1/masterdata/requests"})
@RequiredArgsConstructor
public class UserMasterDataRequestController {

	private final MasterDataRequestService masterDataRequestService;
	private final MerchantDuplicateService merchantDuplicateService;

	@PostMapping("/institution")
	public BaseResponse<MasterDataRequestDTO> createInstitutionRequest(
			@RequestHeader(value = "X-User-Id", required = false) String headerUserId,
			@Valid @RequestBody CreateInstitutionRequestDTO dto) {
		String userId = resolveUserId(headerUserId);
		MasterDataRequestDTO created = masterDataRequestService.createInstitutionRequest(userId, dto);
		return BaseResponse.ok(created);
	}

	@PostMapping("/merchant")
	public BaseResponse<MasterDataRequestDTO> createMerchantRequest(
			@RequestHeader(value = "X-User-Id", required = false) String headerUserId,
			@Valid @RequestBody CreateMerchantRequestDTO dto) {
		String userId = resolveUserId(headerUserId);
		MasterDataRequestDTO created = masterDataRequestService.createMerchantRequest(userId, dto);
		return BaseResponse.ok(created);
	}

	@GetMapping("/merchant/search-duplicates")
	public BaseResponse<List<MerchantDuplicateCandidateDTO>> searchMerchantDuplicates(
			@RequestParam String name,
			@RequestParam(required = false) Long countryId,
			@RequestParam(required = false, defaultValue = "LOCAL") String scope) {
		List<MerchantDuplicateCandidateDTO> duplicates = merchantDuplicateService.findDuplicates(name, countryId, scope);
		return BaseResponse.ok(duplicates);
	}

	@GetMapping("/my")
	public BaseResponse<List<MasterDataRequestDTO>> listMyRequests(
			@RequestHeader(value = "X-User-Id", required = false) String headerUserId) {
		String userId = resolveUserId(headerUserId);
		return BaseResponse.ok(masterDataRequestService.listUserRequests(userId));
	}

	@GetMapping("/my/{id}")
	public BaseResponse<MasterDataRequestDetailDTO> getMyRequestDetail(
			@RequestHeader(value = "X-User-Id", required = false) String headerUserId,
			@PathVariable String id) {
		String userId = resolveUserId(headerUserId);
		return BaseResponse.ok(masterDataRequestService.getUserRequestDetail(userId, id));
	}

	private String resolveUserId(String headerUserId) {
		if (headerUserId != null && !headerUserId.isBlank()) {
			return headerUserId.trim();
		}
		Authentication auth = SecurityContextHolder.getContext().getAuthentication();
		if (auth != null && auth.getName() != null && !auth.getName().isBlank() && !"anonymousUser".equals(auth.getName())) {
			return auth.getName();
		}
		throw new BusinessException("UNAUTHORIZED", "Authenticated user identity could not be verified");
	}
}
