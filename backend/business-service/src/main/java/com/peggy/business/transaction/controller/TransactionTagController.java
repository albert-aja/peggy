package com.peggy.business.transaction.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.transaction.converter.TransactionTagConverter;
import com.peggy.business.transaction.entity.TransactionTag;
import com.peggy.business.transaction.dto.TransactionTagDTO;
import com.peggy.business.transaction.service.TransactionTagService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * CRUD endpoints for the {@code transaction_tags} join table. No update
 * endpoint - tags are attached or detached, never mutated in place.
 */
@RestController
@RequestMapping("/api/transaction-tags")
@RequiredArgsConstructor
public class TransactionTagController {

	private final TransactionTagService transactionTagService;
	private final TransactionTagConverter transactionTagConverter;

	@GetMapping
	public BaseResponse<List<TransactionTagDTO>> list(
			@RequestParam(required = false) Long transactionId,
			@RequestParam(required = false) Long tagId) {
		List<TransactionTag> entities;
		if (transactionId != null) {
			entities = transactionTagService.listByTransactionId(transactionId);
		} else if (tagId != null) {
			entities = transactionTagService.listByTagId(tagId);
		} else {
			entities = transactionTagService.list();
		}
		return BaseResponse.ok(entities.stream().map(transactionTagConverter::toDto).toList());
	}

	@PostMapping
	public BaseResponse<TransactionTagDTO> create(@Valid @RequestBody TransactionTagDTO dto) {
		dto.setId(null);
		TransactionTag entity = transactionTagConverter.toEntity(dto);
		transactionTagService.save(entity);
		return BaseResponse.ok(transactionTagConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@PathVariable Long id) {
		TransactionTag entity = transactionTagService.getById(id);
		if (entity == null) {
			throw new BusinessException("TRANSACTION_TAG_NOT_FOUND", "Relation not found: " + id);
		}
		transactionTagService.removeById(id);
		return BaseResponse.ok(null);
	}
}
