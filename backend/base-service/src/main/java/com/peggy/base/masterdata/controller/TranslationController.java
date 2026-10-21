package com.peggy.base.masterdata.controller;

import com.peggy.base.common.exception.BusinessException;
import com.peggy.base.masterdata.converter.TranslationConverter;
import com.peggy.base.masterdata.dto.TranslationDTO;
import com.peggy.base.masterdata.entity.Translation;
import com.peggy.base.masterdata.service.TranslationService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping({"/api/masterdata/translations", "/api/translations"})
@RequiredArgsConstructor
public class TranslationController {

	private final TranslationService translationService;
	private final TranslationConverter translationConverter;

	@GetMapping
	public BaseResponse<List<TranslationDTO>> list() {
		return BaseResponse.ok(translationService.list().stream().map(translationConverter::toDto).toList());
	}

	/**
	 * Resolves the localized value for a single entity field, or {@code null} if not translated.
	 */
	@GetMapping("/lookup")
	public BaseResponse<TranslationDTO> lookup(
			@RequestParam String entityType,
			@RequestParam Long entityId,
			@RequestParam String field,
			@RequestParam String languageCode) {
		Translation entity = translationService.findValue(entityType, entityId, field, languageCode);
		return BaseResponse.ok(entity == null ? null : translationConverter.toDto(entity));
	}

	@GetMapping("/{id}")
	public BaseResponse<TranslationDTO> getById(@PathVariable Long id) {
		return BaseResponse.ok(translationConverter.toDto(require(id)));
	}

	@PostMapping
	public BaseResponse<TranslationDTO> create(@Valid @RequestBody TranslationDTO dto) {
		dto.setId(null);
		Translation entity = translationConverter.toEntity(dto);
		translationService.save(entity);
		return BaseResponse.ok(translationConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<TranslationDTO> update(@PathVariable Long id, @Valid @RequestBody TranslationDTO dto) {
		require(id);
		dto.setId(id);
		Translation entity = translationConverter.toEntity(dto);
		translationService.updateById(entity);
		return BaseResponse.ok(translationConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@PathVariable Long id) {
		require(id);
		translationService.removeById(id);
		return BaseResponse.ok(null);
	}

	private Translation require(Long id) {
		Translation entity = translationService.getById(id);
		if (entity == null) {
			throw new BusinessException("TRANSLATION_NOT_FOUND", "Translation not found: " + id);
		}
		return entity;
	}
}
