package com.peggy.base.masterdata.controller;

import com.peggy.base.common.exception.BusinessException;
import com.peggy.base.masterdata.converter.InstitutionTypeConverter;
import com.peggy.base.masterdata.dto.InstitutionTypeDTO;
import com.peggy.base.masterdata.entity.InstitutionType;
import com.peggy.base.masterdata.service.InstitutionTypeService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping({"/api/masterdata/institution-types", "/api/institution-types"})
@RequiredArgsConstructor
public class InstitutionTypeController {

	private final InstitutionTypeService institutionTypeService;
	private final InstitutionTypeConverter institutionTypeConverter;

	@GetMapping
	public BaseResponse<List<InstitutionTypeDTO>> list() {
		return BaseResponse.ok(institutionTypeService.list().stream().map(institutionTypeConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<InstitutionTypeDTO> getById(@PathVariable Long id) {
		return BaseResponse.ok(institutionTypeConverter.toDto(require(id)));
	}

	@PostMapping
	public BaseResponse<InstitutionTypeDTO> create(@Valid @RequestBody InstitutionTypeDTO dto) {
		dto.setId(null);
		InstitutionType entity = institutionTypeConverter.toEntity(dto);
		institutionTypeService.save(entity);
		return BaseResponse.ok(institutionTypeConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<InstitutionTypeDTO> update(@PathVariable Long id, @Valid @RequestBody InstitutionTypeDTO dto) {
		require(id);
		dto.setId(id);
		InstitutionType entity = institutionTypeConverter.toEntity(dto);
		institutionTypeService.updateById(entity);
		return BaseResponse.ok(institutionTypeConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@PathVariable Long id) {
		require(id);
		institutionTypeService.removeById(id);
		return BaseResponse.ok(null);
	}

	private InstitutionType require(Long id) {
		InstitutionType entity = institutionTypeService.getById(id);
		if (entity == null) {
			throw new BusinessException("INSTITUTION_TYPE_NOT_FOUND", "Institution type not found: " + id);
		}
		return entity;
	}
}
