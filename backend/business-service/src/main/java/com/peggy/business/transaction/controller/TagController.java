package com.peggy.business.transaction.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.transaction.converter.TagConverter;
import com.peggy.business.transaction.dto.TagDTO;
import com.peggy.business.transaction.entity.Tag;
import com.peggy.business.transaction.service.TagService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Tag endpoints, scoped to the caller identified by the trusted
 * {@code X-User-Id} header injected by api-gateway.
 */
@RestController
@RequestMapping("/api/tags")
@RequiredArgsConstructor
public class TagController {

	private final TagService tagService;
	private final TagConverter tagConverter;

	@GetMapping
	public BaseResponse<List<TagDTO>> list(@RequestHeader("X-User-Id") Long userId) {
		return BaseResponse.ok(tagService.listByUserId(userId).stream().map(tagConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<TagDTO> getById(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		return BaseResponse.ok(tagConverter.toDto(requireOwned(userId, id)));
	}

	@PostMapping
	public BaseResponse<TagDTO> create(@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody TagDTO dto) {
		dto.setId(null);
		dto.setUserId(userId);
		Tag entity = tagConverter.toEntity(dto);
		tagService.save(entity);
		return BaseResponse.ok(tagConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<TagDTO> update(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id, @Valid @RequestBody TagDTO dto) {
		requireOwned(userId, id);
		dto.setId(id);
		dto.setUserId(userId);
		Tag entity = tagConverter.toEntity(dto);
		tagService.updateById(entity);
		return BaseResponse.ok(tagConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		requireOwned(userId, id);
		tagService.removeById(id);
		return BaseResponse.ok(null);
	}

	private Tag requireOwned(Long userId, Long id) {
		Tag entity = tagService.getById(id);
		if (entity == null || !userId.equals(entity.getUserId())) {
			throw new BusinessException("TAG_NOT_FOUND", "Tag not found: " + id);
		}
		return entity;
	}
}
