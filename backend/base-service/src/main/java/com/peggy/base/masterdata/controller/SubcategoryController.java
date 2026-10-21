package com.peggy.base.masterdata.controller;

import com.peggy.base.common.exception.BusinessException;
import com.peggy.base.masterdata.converter.SubcategoryConverter;
import com.peggy.base.masterdata.dto.SubcategoryDTO;
import com.peggy.base.masterdata.entity.Subcategory;
import com.peggy.base.masterdata.service.SubcategoryService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping({"/api/masterdata/subcategories", "/api/subcategories"})
@RequiredArgsConstructor
public class SubcategoryController {

	private final SubcategoryService subcategoryService;
	private final SubcategoryConverter subcategoryConverter;

	@GetMapping
	public BaseResponse<List<SubcategoryDTO>> list(@RequestParam(required = false) Long categoryId) {
		List<Subcategory> entities = categoryId != null
				? subcategoryService.listByCategoryId(categoryId)
				: subcategoryService.list();
		return BaseResponse.ok(entities.stream().map(subcategoryConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<SubcategoryDTO> getById(@PathVariable Long id) {
		return BaseResponse.ok(subcategoryConverter.toDto(require(id)));
	}

	@PostMapping
	public BaseResponse<SubcategoryDTO> create(@Valid @RequestBody SubcategoryDTO dto) {
		dto.setId(null);
		Subcategory entity = subcategoryConverter.toEntity(dto);
		subcategoryService.save(entity);
		return BaseResponse.ok(subcategoryConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<SubcategoryDTO> update(@PathVariable Long id, @Valid @RequestBody SubcategoryDTO dto) {
		require(id);
		dto.setId(id);
		Subcategory entity = subcategoryConverter.toEntity(dto);
		subcategoryService.updateById(entity);
		return BaseResponse.ok(subcategoryConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@PathVariable Long id) {
		require(id);
		subcategoryService.removeById(id);
		return BaseResponse.ok(null);
	}

	private Subcategory require(Long id) {
		Subcategory entity = subcategoryService.getById(id);
		if (entity == null) {
			throw new BusinessException("SUBCATEGORY_NOT_FOUND", "Subcategory not found: " + id);
		}
		return entity;
	}
}
