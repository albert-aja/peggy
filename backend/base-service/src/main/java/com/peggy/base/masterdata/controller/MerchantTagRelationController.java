package com.peggy.base.masterdata.controller;

import com.peggy.base.common.exception.BusinessException;
import com.peggy.base.masterdata.converter.MerchantTagRelationConverter;
import com.peggy.base.masterdata.dto.MerchantTagRelationDTO;
import com.peggy.base.masterdata.entity.MerchantTagRelation;
import com.peggy.base.masterdata.service.MerchantTagRelationService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * CRUD endpoints for the {@code merchant_tag_relations} join table. No update
 * endpoint - relations are created or deleted, never mutated in place.
 */
@RestController
@RequestMapping("/api/masterdata/merchant-tag-relations")
@RequiredArgsConstructor
public class MerchantTagRelationController {

	private final MerchantTagRelationService merchantTagRelationService;
	private final MerchantTagRelationConverter merchantTagRelationConverter;

	@GetMapping
	public BaseResponse<List<MerchantTagRelationDTO>> list(
			@RequestParam(required = false) Long merchantId,
			@RequestParam(required = false) Long tagId) {
		List<MerchantTagRelation> entities;
		if (merchantId != null) {
			entities = merchantTagRelationService.listByMerchantId(merchantId);
		} else if (tagId != null) {
			entities = merchantTagRelationService.listByTagId(tagId);
		} else {
			entities = merchantTagRelationService.list();
		}
		return BaseResponse.ok(entities.stream().map(merchantTagRelationConverter::toDto).toList());
	}

	@PostMapping
	public BaseResponse<MerchantTagRelationDTO> create(@Valid @RequestBody MerchantTagRelationDTO dto) {
		dto.setId(null);
		MerchantTagRelation entity = merchantTagRelationConverter.toEntity(dto);
		merchantTagRelationService.save(entity);
		return BaseResponse.ok(merchantTagRelationConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@PathVariable Long id) {
		MerchantTagRelation entity = merchantTagRelationService.getById(id);
		if (entity == null) {
			throw new BusinessException("MERCHANT_TAG_RELATION_NOT_FOUND", "Relation not found: " + id);
		}
		merchantTagRelationService.removeById(id);
		return BaseResponse.ok(null);
	}
}
