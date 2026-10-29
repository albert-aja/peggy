package com.peggy.base.masterdata.controller;

import com.peggy.base.common.exception.BusinessException;
import com.peggy.base.masterdata.converter.InstitutionConverter;
import com.peggy.base.masterdata.dto.InstitutionDTO;
import com.peggy.base.masterdata.entity.Institution;
import com.peggy.base.masterdata.service.InstitutionService;
import com.peggy.base.masterdata.service.MasterDataRevisionService;
import com.peggy.base.masterdata.support.SvgIconSanitizer;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping({"/api/masterdata/institutions", "/api/institutions"})
@RequiredArgsConstructor
public class InstitutionController {

	private final InstitutionService institutionService;
	private final InstitutionConverter institutionConverter;
	private final MasterDataRevisionService revisionService;

	@GetMapping
	public BaseResponse<List<InstitutionDTO>> list() {
		return BaseResponse.ok(institutionService.list().stream().map(institutionConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<InstitutionDTO> getById(@PathVariable Long id) {
		return BaseResponse.ok(institutionConverter.toDto(require(id)));
	}

	@PostMapping
	public BaseResponse<InstitutionDTO> create(@Valid @RequestBody InstitutionDTO dto,
			@RequestHeader(value = "X-User-Id", required = false) String actorId) {
		dto.setId(null);
		dto.setIconLogo(SvgIconSanitizer.sanitizeReference(dto.getIconLogo()));
		Institution entity = institutionConverter.toEntity(dto);
		institutionService.save(entity);
		revisionService.recordChange(MasterDataRevisionService.INSTITUTION, entity.getId(),
				MasterDataRevisionService.CREATE, null, institutionService.getById(entity.getId()), actorId);
		return BaseResponse.ok(institutionConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<InstitutionDTO> update(@PathVariable Long id, @Valid @RequestBody InstitutionDTO dto,
			@RequestHeader(value = "X-User-Id", required = false) String actorId) {
		Institution existing = require(id);
		dto.setId(id);
		if (!java.util.Objects.equals(dto.getIconLogo(), existing.getIconLogo()) ||
				(dto.getIconLogo() != null && dto.getIconLogo().trim().startsWith("<"))) {
			dto.setIconLogo(SvgIconSanitizer.sanitizeReference(dto.getIconLogo()));
		}
		Institution entity = institutionConverter.toEntity(dto);
		institutionService.updateById(entity);
		revisionService.recordChange(MasterDataRevisionService.INSTITUTION, id,
				MasterDataRevisionService.UPDATE, existing, institutionService.getById(id), actorId);
		return BaseResponse.ok(institutionConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@PathVariable Long id,
			@RequestHeader(value = "X-User-Id", required = false) String actorId) {
		Institution before = require(id);
		institutionService.removeById(id);
		revisionService.recordChange(MasterDataRevisionService.INSTITUTION, id,
				MasterDataRevisionService.DELETE, before, null, actorId);
		return BaseResponse.ok(null);
	}

	private Institution require(Long id) {
		Institution entity = institutionService.getById(id);
		if (entity == null) {
			throw new BusinessException("INSTITUTION_NOT_FOUND", "Institution not found: " + id);
		}
		return entity;
	}
}
