package com.peggy.base.masterdata.controller;

import com.peggy.base.common.exception.BusinessException;
import com.peggy.base.masterdata.converter.MerchantTagConverter;
import com.peggy.base.masterdata.dto.MerchantTagDTO;
import com.peggy.base.masterdata.entity.MerchantTag;
import com.peggy.base.masterdata.service.MerchantTagService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping({"/api/masterdata/merchant-tags", "/api/merchant-tags"})
@RequiredArgsConstructor
public class MerchantTagController {

	private final MerchantTagService merchantTagService;
	private final MerchantTagConverter merchantTagConverter;

	@GetMapping
	public BaseResponse<List<MerchantTagDTO>> list() {
		return BaseResponse.ok(merchantTagService.list().stream().map(merchantTagConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<MerchantTagDTO> getById(@PathVariable Long id) {
		return BaseResponse.ok(merchantTagConverter.toDto(require(id)));
	}

	@PostMapping
	public BaseResponse<MerchantTagDTO> create(@Valid @RequestBody MerchantTagDTO dto) {
		dto.setId(null);
		MerchantTag entity = merchantTagConverter.toEntity(dto);
		merchantTagService.save(entity);
		return BaseResponse.ok(merchantTagConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<MerchantTagDTO> update(@PathVariable Long id, @Valid @RequestBody MerchantTagDTO dto) {
		require(id);
		dto.setId(id);
		MerchantTag entity = merchantTagConverter.toEntity(dto);
		merchantTagService.updateById(entity);
		return BaseResponse.ok(merchantTagConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@PathVariable Long id) {
		require(id);
		merchantTagService.removeById(id);
		return BaseResponse.ok(null);
	}

	private MerchantTag require(Long id) {
		MerchantTag entity = merchantTagService.getById(id);
		if (entity == null) {
			throw new BusinessException("MERCHANT_TAG_NOT_FOUND", "Merchant tag not found: " + id);
		}
		return entity;
	}
}
