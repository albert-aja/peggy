package com.peggy.business.transaction.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.transaction.converter.TransactionEntityConverter;
import com.peggy.business.transaction.dto.TransactionEntityDTO;
import com.peggy.business.transaction.entity.TransactionEntity;
import com.peggy.business.transaction.service.TransactionEntityService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Endpoints for transaction counterparties, scoped to the caller identified by
 * the trusted {@code X-User-Id} header injected by api-gateway.
 */
@RestController
@RequestMapping("/api/transaction-entities")
@RequiredArgsConstructor
public class TransactionEntityController {

	private final TransactionEntityService transactionEntityService;
	private final TransactionEntityConverter transactionEntityConverter;

	@GetMapping
	public BaseResponse<List<TransactionEntityDTO>> list(@RequestHeader("X-User-Id") Long userId) {
		return BaseResponse.ok(transactionEntityService.listByUserId(userId).stream()
				.map(transactionEntityConverter::toDto)
				.toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<TransactionEntityDTO> getById(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		return BaseResponse.ok(transactionEntityConverter.toDto(requireOwned(userId, id)));
	}

	@PostMapping
	public BaseResponse<TransactionEntityDTO> create(
			@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody TransactionEntityDTO dto) {
		dto.setId(null);
		dto.setUserId(userId);
		TransactionEntity entity = transactionEntityConverter.toEntity(dto);
		transactionEntityService.save(entity);
		return BaseResponse.ok(transactionEntityConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<TransactionEntityDTO> update(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id, @Valid @RequestBody TransactionEntityDTO dto) {
		requireOwned(userId, id);
		dto.setId(id);
		dto.setUserId(userId);
		TransactionEntity entity = transactionEntityConverter.toEntity(dto);
		transactionEntityService.updateById(entity);
		return BaseResponse.ok(transactionEntityConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		requireOwned(userId, id);
		transactionEntityService.removeById(id);
		return BaseResponse.ok(null);
	}

	private TransactionEntity requireOwned(Long userId, Long id) {
		TransactionEntity entity = transactionEntityService.getById(id);
		if (entity == null || !userId.equals(entity.getUserId())) {
			throw new BusinessException("TRANSACTION_ENTITY_NOT_FOUND", "Entity not found: " + id);
		}
		return entity;
	}
}
