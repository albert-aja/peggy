package com.peggy.base.masterdata.controller;

import com.peggy.base.common.exception.BusinessException;
import com.peggy.base.masterdata.converter.CategoryConverter;
import com.peggy.base.masterdata.dto.CategoryDTO;
import com.peggy.base.masterdata.entity.Category;
import com.peggy.base.masterdata.service.CategoryService;
import com.peggy.base.masterdata.service.MasterDataRevisionService;
import com.peggy.base.masterdata.support.SvgIconSanitizer;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping({"/api/masterdata/categories", "/api/categories"})
@RequiredArgsConstructor
public class CategoryController {

	private final CategoryService categoryService;
	private final CategoryConverter categoryConverter;
	private final MasterDataRevisionService revisionService;

	@GetMapping
	public BaseResponse<List<CategoryDTO>> list(@RequestParam(required = false) String type) {
		List<Category> entities = type != null ? categoryService.listByType(type) : categoryService.list();
		return BaseResponse.ok(entities.stream().map(categoryConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<CategoryDTO> getById(@PathVariable Long id) {
		return BaseResponse.ok(categoryConverter.toDto(require(id)));
	}

	@PostMapping
	public BaseResponse<CategoryDTO> create(@Valid @RequestBody CategoryDTO dto,
			@RequestHeader(value = "X-User-Id", required = false) String actorId) {
		dto.setId(null);
		dto.setSvgPath(SvgIconSanitizer.sanitizeReference(dto.getSvgPath()));
		Category entity = categoryConverter.toEntity(dto);
		categoryService.save(entity);
		revisionService.recordChange(MasterDataRevisionService.CATEGORY, entity.getId(),
				MasterDataRevisionService.CREATE, null, categoryService.getById(entity.getId()), actorId);
		return BaseResponse.ok(categoryConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<CategoryDTO> update(@PathVariable Long id, @Valid @RequestBody CategoryDTO dto,
			@RequestHeader(value = "X-User-Id", required = false) String actorId) {
		Category existing = require(id);
		dto.setId(id);
		if (!java.util.Objects.equals(dto.getSvgPath(), existing.getSvgPath()) ||
				(dto.getSvgPath() != null && dto.getSvgPath().trim().startsWith("<"))) {
			dto.setSvgPath(SvgIconSanitizer.sanitizeReference(dto.getSvgPath()));
		}
		Category entity = categoryConverter.toEntity(dto);
		categoryService.updateById(entity);
		revisionService.recordChange(MasterDataRevisionService.CATEGORY, id,
				MasterDataRevisionService.UPDATE, existing, categoryService.getById(id), actorId);
		return BaseResponse.ok(categoryConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@PathVariable Long id,
			@RequestHeader(value = "X-User-Id", required = false) String actorId) {
		Category before = require(id);
		categoryService.removeById(id);
		revisionService.recordChange(MasterDataRevisionService.CATEGORY, id,
				MasterDataRevisionService.DELETE, before, null, actorId);
		return BaseResponse.ok(null);
	}

	private Category require(Long id) {
		Category entity = categoryService.getById(id);
		if (entity == null) {
			throw new BusinessException("CATEGORY_NOT_FOUND", "Category not found: " + id);
		}
		return entity;
	}
}
