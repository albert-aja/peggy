package com.peggy.business.transaction.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.infrastructure.cache.RedisKeyConstants;
import com.peggy.business.infrastructure.cache.RedisService;
import com.peggy.business.transaction.converter.TransactionConverter;
import com.peggy.business.transaction.dto.TransactionDTO;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transaction.service.TransactionService;
import com.peggy.business.transaction.support.NoteTags;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;
import java.util.concurrent.TimeUnit;

/**
 * Transaction endpoints, scoped to the caller identified by the trusted
 * {@code X-User-Id} header injected by api-gateway after JWT validation.
 * Pocket balance adjustments are applied atomically on create, update, and delete.
 * Protected by Redis distributed idempotency locks, replay cache, and pocket cache evictions.
 */
@RestController
@RequestMapping("/api/transactions")
@RequiredArgsConstructor
public class TransactionController {

	private final TransactionService transactionService;
	private final TransactionConverter transactionConverter;
	private final RedisService redisService;

	@GetMapping
	public BaseResponse<List<TransactionDTO>> list(
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam(required = false) Long pocketId,
			@RequestParam(required = false) List<String> tags,
			@RequestParam(defaultValue = "any") String tagMatchMode) {
		if (!"any".equals(tagMatchMode) && !"all".equals(tagMatchMode)) {
			throw new BusinessException("INVALID_TAG_MODE", "tagMatchMode must be any or all");
		}
		return BaseResponse.ok(transactionService.listByUserId(userId).stream()
				.filter(tx -> pocketId == null || pocketId.equals(tx.getPocketId()))
				.map(transactionConverter::toDto)
				.filter(tx -> NoteTags.matches(tx.getTags(), tags, "all".equals(tagMatchMode)))
				.toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<TransactionDTO> getById(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		return BaseResponse.ok(transactionConverter.toDto(requireOwned(userId, id)));
	}

	@PostMapping
	public BaseResponse<TransactionDTO> create(
			@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody TransactionDTO dto) {
		if (dto.getExecutionKey() != null && !dto.getExecutionKey().isBlank()) {
			String idempotencyKey = String.format(RedisKeyConstants.IDEMPOTENCY_KEY, userId, dto.getExecutionKey());

			// 1. Check Redis idempotency replay cache
			TransactionDTO cached = redisService.get(idempotencyKey, TransactionDTO.class);
			if (cached != null) {
				return BaseResponse.ok(cached);
			}

			// 2. Acquire Redis distributed lock (TTL = 10s) to prevent concurrent double-submits
			String lockKey = String.format(RedisKeyConstants.IDEMPOTENCY_LOCK, userId, dto.getExecutionKey());
			String lockToken = UUID.randomUUID().toString();
			boolean acquired = redisService.acquireLock(lockKey, lockToken, 10);
			if (!acquired) {
				throw new BusinessException("DUPLICATE_SUBMISSION", "Duplicate transaction submission in progress. Please wait.");
			}

			try {
				// DB check fallback
				Transaction existing = transactionService.findByExecutionKey(userId, dto.getExecutionKey());
				if (existing != null) {
					TransactionDTO res = transactionConverter.toDto(existing);
					redisService.setWithTtl(idempotencyKey, res, 24, TimeUnit.HOURS);
					return BaseResponse.ok(res);
				}

				Transaction entity = transactionConverter.toEntity(dto);
				Transaction created = transactionService.createTransaction(userId, entity);
				TransactionDTO result = transactionConverter.toDto(created);

				// Cache idempotent result for 24h & evict user pocket cache
				redisService.setWithTtl(idempotencyKey, result, 24, TimeUnit.HOURS);
				redisService.evictUserPocketsCache(userId);
				return BaseResponse.ok(result);
			} finally {
				redisService.releaseLock(lockKey, lockToken);
			}
		}

		Transaction entity = transactionConverter.toEntity(dto);
		Transaction created = transactionService.createTransaction(userId, entity);
		redisService.evictUserPocketsCache(userId);
		return BaseResponse.ok(transactionConverter.toDto(created));
	}

	@PostMapping("/sync")
	public BaseResponse<com.peggy.business.transaction.dto.TransactionBatchSyncResponse> syncBatch(
			@RequestHeader("X-User-Id") Long userId,
			@Valid @RequestBody com.peggy.business.transaction.dto.TransactionBatchSyncRequest request) {
		com.peggy.business.transaction.dto.TransactionBatchSyncResponse response = transactionService.syncBatch(userId, request);
		redisService.evictUserPocketsCache(userId);
		return BaseResponse.ok(response);
	}

	@PostMapping("/sync/resolve")
	public BaseResponse<com.peggy.business.transaction.dto.TransactionSyncResultDTO> resolveConflict(
			@RequestHeader("X-User-Id") Long userId,
			@Valid @RequestBody com.peggy.business.transaction.dto.SyncConflictResolutionRequest request) {
		com.peggy.business.transaction.dto.TransactionSyncResultDTO response = transactionService.resolveConflict(userId, request);
		redisService.evictUserPocketsCache(userId);
		return BaseResponse.ok(response);
	}

	@PutMapping("/{id}")
	public BaseResponse<TransactionDTO> update(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id, @Valid @RequestBody TransactionDTO dto) {
		Transaction entity = transactionConverter.toEntity(dto);
		Transaction updated = transactionService.updateTransaction(userId, id, entity);
		redisService.evictUserPocketsCache(userId);
		return BaseResponse.ok(transactionConverter.toDto(updated));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		transactionService.deleteTransaction(userId, id);
		redisService.evictUserPocketsCache(userId);
		return BaseResponse.ok(null);
	}

	@PostMapping("/{id}/void")
	public BaseResponse<TransactionDTO> voidTransaction(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long id,
			@RequestParam(required = false, defaultValue = "User voided transaction") String reason) {
		Transaction voided = transactionService.voidTransaction(userId, id, reason);
		redisService.evictUserPocketsCache(userId);
		return BaseResponse.ok(transactionConverter.toDto(voided));
	}

	@PostMapping("/{id}/restore")
	public BaseResponse<TransactionDTO> restoreTransaction(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long id,
			@RequestParam(required = false, defaultValue = "User restored transaction") String reason) {
		Transaction restored = transactionService.restoreTransaction(userId, id, reason);
		redisService.evictUserPocketsCache(userId);
		return BaseResponse.ok(transactionConverter.toDto(restored));
	}

	private Transaction requireOwned(Long userId, Long id) {
		Transaction entity = transactionService.getById(id);
		if (entity == null || !entity.getUserId().equals(userId)) {
			throw new BusinessException("TRANSACTION_NOT_FOUND", "Transaction not found: " + id);
		}
		return entity;
	}
}
