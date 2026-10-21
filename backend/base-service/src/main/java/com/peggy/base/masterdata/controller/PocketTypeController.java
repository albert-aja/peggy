package com.peggy.base.masterdata.controller;

import com.peggy.base.common.exception.BusinessException;
import com.peggy.base.masterdata.converter.PocketTypeConverter;
import com.peggy.base.masterdata.dto.PocketTypeDTO;
import com.peggy.base.masterdata.entity.PocketType;
import com.peggy.base.masterdata.service.PocketTypeService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping({"/api/masterdata/pocket-types", "/api/pocket-types"})
@RequiredArgsConstructor
public class PocketTypeController {

	private final PocketTypeService pocketTypeService;
	private final PocketTypeConverter pocketTypeConverter;

	@GetMapping
	public BaseResponse<List<PocketTypeDTO>> list() {
		return BaseResponse.ok(pocketTypeService.list().stream().map(pocketTypeConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<PocketTypeDTO> getById(@PathVariable Long id) {
		return BaseResponse.ok(pocketTypeConverter.toDto(require(id)));
	}

	@PostMapping
	public BaseResponse<PocketTypeDTO> create(@Valid @RequestBody PocketTypeDTO dto) {
		dto.setId(null);
		PocketType entity = pocketTypeConverter.toEntity(dto);
		pocketTypeService.save(entity);
		return BaseResponse.ok(pocketTypeConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<PocketTypeDTO> update(@PathVariable Long id, @Valid @RequestBody PocketTypeDTO dto) {
		require(id);
		dto.setId(id);
		PocketType entity = pocketTypeConverter.toEntity(dto);
		pocketTypeService.updateById(entity);
		return BaseResponse.ok(pocketTypeConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@PathVariable Long id) {
		require(id);
		pocketTypeService.removeById(id);
		return BaseResponse.ok(null);
	}

	private PocketType require(Long id) {
		PocketType entity = pocketTypeService.getById(id);
		if (entity == null) {
			throw new BusinessException("POCKET_TYPE_NOT_FOUND", "Pocket type not found: " + id);
		}
		return entity;
	}
}
