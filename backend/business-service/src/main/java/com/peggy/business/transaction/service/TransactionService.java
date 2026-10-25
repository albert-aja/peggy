package com.peggy.business.transaction.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.transaction.entity.Transaction;

import java.util.List;

/**
 * Service contract for {@code Transaction}.
 */
public interface TransactionService extends IService<Transaction> {

	List<Transaction> listByUserId(Long userId);

	List<Transaction> listByPocketId(Long pocketId);

	/**
	 * Looks up a transaction previously created with the given idempotency key,
	 * for a given user (mirrors the {@code uniq_execution_key} constraint).
	 */
	Transaction findByExecutionKey(Long userId, String executionKey);

	/**
	 * Looks up a transaction by user ID and client-generated UUID.
	 */
	Transaction findByClientId(Long userId, String clientId);

	Transaction createTransaction(Long userId, Transaction transaction);

	Transaction updateTransaction(Long userId, Long id, Transaction transaction);

	void deleteTransaction(Long userId, Long id);

	/**
	 * Voids a transaction, reversing its financial balance impact on the associated pocket.
	 */
	Transaction voidTransaction(Long userId, Long id, String reason);

	/**
	 * Restores a previously voided or soft-deleted transaction, re-applying its financial balance impact.
	 */
	Transaction restoreTransaction(Long userId, Long id, String reason);

	/**
	 * Process a bounded batch of synchronization operations from an offline mobile client.
	 */
	com.peggy.business.transaction.dto.TransactionBatchSyncResponse syncBatch(
			Long userId,
			com.peggy.business.transaction.dto.TransactionBatchSyncRequest request);

	/**
	 * Resolves an offline synchronization conflict with server-side optimistic revalidation.
	 */
	com.peggy.business.transaction.dto.TransactionSyncResultDTO resolveConflict(
			Long userId,
			com.peggy.business.transaction.dto.SyncConflictResolutionRequest request);
}
