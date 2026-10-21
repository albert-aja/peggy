package com.peggy.base.masterdata.controller;

import com.peggy.base.common.exception.BusinessException;
import com.peggy.base.masterdata.converter.MerchantConverter;
import com.peggy.base.masterdata.dto.MerchantDTO;
import com.peggy.base.masterdata.entity.Merchant;
import com.peggy.base.masterdata.service.MerchantService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping({"/api/masterdata/merchants", "/api/merchants"})
@RequiredArgsConstructor
public class MerchantController {

	private final MerchantService merchantService;
	private final MerchantConverter merchantConverter;

	@GetMapping
	public BaseResponse<List<MerchantDTO>> list(@RequestParam(required = false) Long userId) {
		List<Merchant> entities = userId != null ? merchantService.listByUserId(userId) : merchantService.list();
		return BaseResponse.ok(entities.stream().map(merchantConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<MerchantDTO> getById(@PathVariable Long id) {
		return BaseResponse.ok(merchantConverter.toDto(require(id)));
	}

	@PostMapping
	public BaseResponse<MerchantDTO> create(@Valid @RequestBody MerchantDTO dto) {
		dto.setId(null);
		Merchant entity = merchantConverter.toEntity(dto);
		merchantService.save(entity);
		return BaseResponse.ok(merchantConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<MerchantDTO> update(@PathVariable Long id, @Valid @RequestBody MerchantDTO dto) {
		require(id);
		dto.setId(id);
		Merchant entity = merchantConverter.toEntity(dto);
		merchantService.updateById(entity);
		return BaseResponse.ok(merchantConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@PathVariable Long id) {
		require(id);
		merchantService.removeById(id);
		return BaseResponse.ok(null);
	}

	private Merchant require(Long id) {
		Merchant entity = merchantService.getById(id);
		if (entity == null) {
			throw new BusinessException("MERCHANT_NOT_FOUND", "Merchant not found: " + id);
		}
		return entity;
	}
}
