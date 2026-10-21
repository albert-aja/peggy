package com.peggy.business.recurring.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.recurring.converter.InterestSourceConverter;
import com.peggy.business.recurring.dto.InterestSourceDTO;
import com.peggy.business.recurring.entity.InterestSource;
import com.peggy.business.recurring.service.InterestSourceService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Interest source endpoints, scoped to the caller identified by the trusted
 * {@code X-User-Id} header injected by api-gateway after JWT validation.
 */
@RestController
@RequestMapping("/api/interest-sources")
@RequiredArgsConstructor
public class InterestSourceController {

	private final InterestSourceService interestSourceService;
	private final InterestSourceConverter interestSourceConverter;

	@GetMapping
	public BaseResponse<List<InterestSourceDTO>> list(@RequestHeader("X-User-Id") Long userId) {
		return BaseResponse.ok(interestSourceService.listByUserId(userId).stream()
				.map(interestSourceConverter::toDto)
				.toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<InterestSourceDTO> getById(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		return BaseResponse.ok(interestSourceConverter.toDto(requireOwned(userId, id)));
	}

	@PostMapping
	public BaseResponse<InterestSourceDTO> create(
			@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody InterestSourceDTO dto) {
		dto.setId(null);
		dto.setUserId(userId);
		if (dto.getIsActive() == null) {
			dto.setIsActive(true);
		}
		InterestSource entity = interestSourceConverter.toEntity(dto);
		interestSourceService.save(entity);
		return BaseResponse.ok(interestSourceConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<InterestSourceDTO> update(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id, @Valid @RequestBody InterestSourceDTO dto) {
		requireOwned(userId, id);
		dto.setId(id);
		dto.setUserId(userId);
		InterestSource entity = interestSourceConverter.toEntity(dto);
		interestSourceService.updateById(entity);
		return BaseResponse.ok(interestSourceConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		requireOwned(userId, id);
		interestSourceService.removeById(id);
		return BaseResponse.ok(null);
	}

	private InterestSource requireOwned(Long userId, Long id) {
		InterestSource entity = interestSourceService.getById(id);
		if (entity == null || !entity.getUserId().equals(userId)) {
			throw new BusinessException("INTEREST_SOURCE_NOT_FOUND", "Interest source not found: " + id);
		}
		return entity;
	}
}
