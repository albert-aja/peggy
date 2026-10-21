package com.peggy.business.merchantpreference.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.merchantpreference.converter.MerchantPreferenceConverter;
import com.peggy.business.merchantpreference.dto.MerchantPreferenceDTO;
import com.peggy.business.merchantpreference.entity.MerchantPreference;
import com.peggy.business.merchantpreference.service.MerchantPreferenceService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Merchant preference endpoints, scoped to caller identified by trusted {@code X-User-Id}.
 */
@RestController
@RequestMapping("/api/merchant-preferences")
@RequiredArgsConstructor
public class MerchantPreferenceController {

	private final MerchantPreferenceService merchantPreferenceService;
	private final MerchantPreferenceConverter merchantPreferenceConverter;

	@GetMapping
	public BaseResponse<List<MerchantPreferenceDTO>> list(@RequestHeader("X-User-Id") Long userId) {
		List<MerchantPreference> list = merchantPreferenceService.listByUserId(userId);
		return BaseResponse.ok(list.stream().map(merchantPreferenceConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<MerchantPreferenceDTO> getById(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		return BaseResponse.ok(merchantPreferenceConverter.toDto(requireOwned(userId, id)));
	}

	@GetMapping("/by-merchant")
	public BaseResponse<MerchantPreferenceDTO> getByMerchant(
			@RequestHeader("X-User-Id") Long userId, @RequestParam String name) {
		MerchantPreference entity = merchantPreferenceService.findByMerchantNormalized(userId, name);
		return BaseResponse.ok(entity != null ? merchantPreferenceConverter.toDto(entity) : null);
	}

	@PostMapping
	public BaseResponse<MerchantPreferenceDTO> create(
			@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody MerchantPreferenceDTO dto) {
		dto.setId(null);
		dto.setUserId(userId);
		MerchantPreference entity = merchantPreferenceConverter.toEntity(dto);
		merchantPreferenceService.save(entity);
		return BaseResponse.ok(merchantPreferenceConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<MerchantPreferenceDTO> update(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long id,
			@Valid @RequestBody MerchantPreferenceDTO dto) {
		requireOwned(userId, id);
		dto.setId(id);
		dto.setUserId(userId);
		MerchantPreference entity = merchantPreferenceConverter.toEntity(dto);
		merchantPreferenceService.updateById(entity);
		return BaseResponse.ok(merchantPreferenceConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		requireOwned(userId, id);
		merchantPreferenceService.removeById(id);
		return BaseResponse.ok(null);
	}

	private MerchantPreference requireOwned(Long userId, Long id) {
		MerchantPreference entity = merchantPreferenceService.getById(id);
		if (entity == null || !entity.getUserId().equals(userId)) {
			throw new BusinessException("MERCHANT_PREFERENCE_NOT_FOUND", "Merchant preference not found: " + id);
		}
		return entity;
	}
}
