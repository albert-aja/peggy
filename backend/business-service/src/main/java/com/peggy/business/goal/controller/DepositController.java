package com.peggy.business.goal.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.goal.converter.DepositConverter;
import com.peggy.business.goal.dto.DepositDTO;
import com.peggy.business.goal.entity.Deposit;
import com.peggy.business.goal.service.DepositService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Deposit endpoints, scoped to the caller identified by the trusted
 * {@code X-User-Id} header injected by api-gateway after JWT validation.
 */
@RestController
@RequestMapping("/api/deposits")
@RequiredArgsConstructor
public class DepositController {

	private final DepositService depositService;
	private final DepositConverter depositConverter;

	@GetMapping
	public BaseResponse<List<DepositDTO>> list(@RequestHeader("X-User-Id") Long userId) {
		return BaseResponse.ok(depositService.listByUserId(userId).stream().map(depositConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<DepositDTO> getById(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		return BaseResponse.ok(depositConverter.toDto(requireOwned(userId, id)));
	}

	@PostMapping
	public BaseResponse<DepositDTO> create(@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody DepositDTO dto) {
		dto.setId(null);
		dto.setUserId(userId);
		Deposit entity = depositConverter.toEntity(dto);
		depositService.save(entity);
		return BaseResponse.ok(depositConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<DepositDTO> update(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id, @Valid @RequestBody DepositDTO dto) {
		requireOwned(userId, id);
		dto.setId(id);
		dto.setUserId(userId);
		Deposit entity = depositConverter.toEntity(dto);
		depositService.updateById(entity);
		return BaseResponse.ok(depositConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		requireOwned(userId, id);
		depositService.removeById(id);
		return BaseResponse.ok(null);
	}

	private Deposit requireOwned(Long userId, Long id) {
		Deposit entity = depositService.getById(id);
		if (entity == null || !entity.getUserId().equals(userId)) {
			throw new BusinessException("DEPOSIT_NOT_FOUND", "Deposit not found: " + id);
		}
		return entity;
	}
}
