package com.peggy.business.transaction.service.impl;
import com.peggy.business.transaction.support.NoteTags;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.pocket.service.PocketEntryEligibilityService;
import com.peggy.business.transaction.converter.TransactionConverter;
import com.peggy.business.transaction.dto.SyncConflictResolutionRequest;
import com.peggy.business.transaction.dto.TransactionBatchSyncRequest;
import com.peggy.business.transaction.dto.TransactionBatchSyncResponse;
import com.peggy.business.transaction.dto.TransactionSyncOperationDTO;
import com.peggy.business.transaction.dto.TransactionSyncResultDTO;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transaction.mapper.TransactionMapper;
import com.peggy.business.transaction.service.TransactionService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.peggy.business.historicalbalance.service.BalanceSnapshotService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Lazy;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;

/**
 * Default implementation of {@link TransactionService} with pocket balance adjustments
 * and offline batch synchronization.
 */
@Service
public class TransactionServiceImpl extends ServiceImpl<TransactionMapper, Transaction> implements TransactionService {

	private final PocketService pocketService;
	private final TransactionConverter transactionConverter;
	private final PocketEntryEligibilityService entryEligibility;
	private BalanceSnapshotService balanceSnapshotService;

	public TransactionServiceImpl(PocketService pocketService, TransactionConverter transactionConverter,
			PocketEntryEligibilityService entryEligibility) {
		this.pocketService = pocketService;
		this.transactionConverter = transactionConverter;
		this.entryEligibility = entryEligibility;
	}

	@Autowired
	public TransactionServiceImpl(
			PocketService pocketService,
			TransactionConverter transactionConverter,
			PocketEntryEligibilityService entryEligibility,
			@Autowired(required = false) @Lazy BalanceSnapshotService balanceSnapshotService) {
		this.pocketService = pocketService;
		this.transactionConverter = transactionConverter;
		this.entryEligibility = entryEligibility;
		this.balanceSnapshotService = balanceSnapshotService;
	}

	private void invalidateSnapshotHistory(Long userId, Long pocketId, LocalDateTime txTime) {
		if (balanceSnapshotService != null && pocketId != null) {
			LocalDate date = txTime != null ? txTime.toLocalDate() : LocalDate.now();
			balanceSnapshotService.invalidateSnapshots(pocketId, date);
			try {
				balanceSnapshotService.triggerRebuild(userId, pocketId, date, LocalDate.now());
			} catch (Exception e) {
				// Non-blocking snapshot rebuild trigger
			}
		}
	}

	@Override
	public List<Transaction> listByUserId(Long userId) {
		return lambdaQuery().eq(Transaction::getUserId, userId).list();
	}

	@Override
	public List<Transaction> listByPocketId(Long pocketId) {
		return lambdaQuery().eq(Transaction::getPocketId, pocketId).list();
	}

	@Override
	public Transaction findByExecutionKey(Long userId, String executionKey) {
		return lambdaQuery()
				.eq(Transaction::getUserId, userId)
				.eq(Transaction::getExecutionKey, executionKey)
				.one();
	}

	@Override
	public Transaction findByClientId(Long userId, String clientId) {
		if (clientId == null || clientId.isBlank()) {
			return null;
		}
		return lambdaQuery()
				.eq(Transaction::getUserId, userId)
				.eq(Transaction::getClientId, clientId)
				.one();
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public Transaction createTransaction(Long userId, Transaction transaction) {
		entryEligibility.requireEligible(userId, transaction.getPocketId(), transaction.getType());

		transaction.setId(null);
		transaction.setUserId(userId);
		if (transaction.getStatus() == null) {
			transaction.setStatus("completed");
		}
		if (transaction.getVersion() == null) {
			transaction.setVersion(1);
		}
		save(transaction);

		BigDecimal delta = calculateBalanceDelta(transaction);
		if (delta.compareTo(BigDecimal.ZERO) != 0) {
			pocketService.adjustBalance(transaction.getPocketId(), delta);
		}

		invalidateSnapshotHistory(userId, transaction.getPocketId(), transaction.getTransactionTime());

		return transaction;
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public Transaction updateTransaction(Long userId, Long id, Transaction transaction) {
		Transaction existing = requireOwned(userId, id);
		entryEligibility.requireEligible(userId, transaction.getPocketId(), transaction.getType());

		// Reverse old effect
		BigDecimal oldDelta = calculateBalanceDelta(existing);
		if (oldDelta.compareTo(BigDecimal.ZERO) != 0) {
			pocketService.adjustBalance(existing.getPocketId(), oldDelta.negate());
		}

		transaction.setId(id);
		transaction.setUserId(userId);
		if (transaction.getStatus() == null) {
			transaction.setStatus("completed");
		}
		int newVersion = (existing.getVersion() != null ? existing.getVersion() : 1) + 1;
		transaction.setVersion(newVersion);
		updateById(transaction);

		// Apply new effect
		BigDecimal newDelta = calculateBalanceDelta(transaction);
		if (newDelta.compareTo(BigDecimal.ZERO) != 0) {
			pocketService.adjustBalance(transaction.getPocketId(), newDelta);
		}

		LocalDate earliest = existing.getTransactionTime() != null ? existing.getTransactionTime().toLocalDate() : LocalDate.now();
		if (transaction.getTransactionTime() != null && transaction.getTransactionTime().toLocalDate().isBefore(earliest)) {
			earliest = transaction.getTransactionTime().toLocalDate();
		}
		invalidateSnapshotHistory(userId, existing.getPocketId(), earliest.atStartOfDay());
		if (transaction.getPocketId() != null && !transaction.getPocketId().equals(existing.getPocketId())) {
			invalidateSnapshotHistory(userId, transaction.getPocketId(), earliest.atStartOfDay());
		}

		return transaction;
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public void deleteTransaction(Long userId, Long id) {
		Transaction existing = requireOwned(userId, id);

		// Reverse effect
		BigDecimal oldDelta = calculateBalanceDelta(existing);
		if (oldDelta.compareTo(BigDecimal.ZERO) != 0) {
			pocketService.adjustBalance(existing.getPocketId(), oldDelta.negate());
		}

		removeById(id);
		invalidateSnapshotHistory(userId, existing.getPocketId(), existing.getTransactionTime());
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public TransactionBatchSyncResponse syncBatch(Long userId, TransactionBatchSyncRequest request) {
		TransactionBatchSyncResponse response = new TransactionBatchSyncResponse();
		if (request == null || request.getOperations() == null || request.getOperations().isEmpty()) {
			return response;
		}

		for (TransactionSyncOperationDTO op : request.getOperations()) {
			TransactionSyncResultDTO result = new TransactionSyncResultDTO();
			result.setOperationId(op.getOperationId());
			result.setClientId(op.getClientId());

			try {
				String opType = op.getType() != null ? op.getType().toUpperCase() : "";
				switch (opType) {
					case "CREATE" -> handleSyncCreate(userId, op, result);
					case "UPDATE" -> handleSyncUpdate(userId, op, result);
					case "DELETE" -> handleSyncDelete(userId, op, result);
					case "VOID" -> handleSyncVoid(userId, op, result);
					case "RESTORE" -> handleSyncRestore(userId, op, result);
					default -> {
						result.setStatus("FAILED");
						result.setMessage("Unsupported operation type: " + op.getType());
					}
				}
			} catch (Exception e) {
				result.setStatus("FAILED");
				result.setMessage(e.getMessage() != null ? e.getMessage() : "Sync operation failed");
			}

			response.getResults().add(result);
		}

		return response;
	}

	private void handleSyncCreate(Long userId, TransactionSyncOperationDTO op, TransactionSyncResultDTO result) {
		// Idempotency check: check if already exists by clientId
		Transaction existing = findByClientId(userId, op.getClientId());
		if (existing != null) {
			result.setStatus("DUPLICATE");
			result.setServerTransactionId(existing.getId());
			result.setServerVersion(existing.getVersion() != null ? existing.getVersion() : 1);
			result.setMessage("Transaction already exists with this client ID");
			result.setCurrentServerData(transactionConverter.toDto(existing));
			return;
		}

		Long pocketId = op.getPocketId();
		if (pocketId == null) {
			List<Pocket> userPockets = pocketService.listByUserId(userId);
			if (userPockets != null && !userPockets.isEmpty()) {
				pocketId = userPockets.get(0).getId();
			}
		}
		entryEligibility.requireEligible(userId, pocketId,
				op.getTransactionType() != null ? op.getTransactionType() : "expense");

		Transaction tx = new Transaction();
		tx.setUserId(userId);
		tx.setPocketId(pocketId);
		tx.setAmount(op.getAmount() != null ? op.getAmount() : BigDecimal.ZERO);
		tx.setType(op.getTransactionType() != null ? op.getTransactionType() : "expense");
		tx.setStatus(op.getStatus() != null ? op.getStatus() : "completed");
		tx.setMerchantName(op.getMerchantName() != null ? op.getMerchantName() : op.getDescription());
		tx.setCategoryId(op.getCategoryId());
		tx.setMetadata(NoteTags.withDescription(op.getMetadata(), op.getDescription()));
		tx.setClientId(op.getClientId());
		tx.setVersion(1);
		tx.setTransactionTime(op.getTransactionTime() != null ? op.getTransactionTime() : LocalDateTime.now());

		save(tx);

		if (pocketId != null) {
			BigDecimal delta = calculateBalanceDelta(tx);
			if (delta.compareTo(BigDecimal.ZERO) != 0) {
				pocketService.adjustBalance(pocketId, delta);
			}
			invalidateSnapshotHistory(userId, pocketId, tx.getTransactionTime());
		}

		result.setStatus("SYNCED");
		result.setServerTransactionId(tx.getId());
		result.setServerVersion(1);
		result.setMessage("Transaction created successfully");
		result.setCurrentServerData(transactionConverter.toDto(tx));
	}

	private void handleSyncUpdate(Long userId, TransactionSyncOperationDTO op, TransactionSyncResultDTO result) {
		Transaction existing = null;
		if (op.getServerTransactionId() != null) {
			existing = getById(op.getServerTransactionId());
		}
		if (existing == null && op.getClientId() != null) {
			existing = findByClientId(userId, op.getClientId());
		}

		if (existing == null) {
			result.setStatus("FAILED");
			result.setMessage("Transaction not found for update: clientId=" + op.getClientId());
			return;
		}

		if (!existing.getUserId().equals(userId)) {
			result.setStatus("FAILED");
			result.setMessage("Transaction does not belong to user");
			return;
		}

		// Optimistic concurrency check
		Integer serverVersion = existing.getVersion() != null ? existing.getVersion() : 1;
		Integer clientVersion = op.getVersion();
		if (clientVersion != null && !clientVersion.equals(serverVersion)) {
			result.setStatus("CONFLICT");
			result.setServerTransactionId(existing.getId());
			result.setServerVersion(serverVersion);
			result.setMessage("Version conflict: server version " + serverVersion + " != client version " + clientVersion);
			result.setCurrentServerData(transactionConverter.toDto(existing));
			result.setConflictReason("VERSION_MISMATCH");

			List<String> conflicts = new java.util.ArrayList<>();
			if (op.getAmount() != null && existing.getAmount() != null && op.getAmount().compareTo(existing.getAmount()) != 0) {
				conflicts.add("amount");
			}
			if (op.getPocketId() != null && !op.getPocketId().equals(existing.getPocketId())) {
				conflicts.add("pocketId");
			}
			if (op.getTransactionType() != null && !op.getTransactionType().equalsIgnoreCase(existing.getType())) {
				conflicts.add("type");
			}
			if (op.getCategoryId() != null && !op.getCategoryId().equals(existing.getCategoryId())) {
				conflicts.add("category");
			}
			if (op.getMerchantName() != null && !op.getMerchantName().equals(existing.getMerchantName())) {
				conflicts.add("merchantName");
			}
			if (op.getTransactionTime() != null && existing.getTransactionTime() != null && !op.getTransactionTime().isEqual(existing.getTransactionTime())) {
				conflicts.add("transactionTime");
			}
			result.setConflictingFields(conflicts);

			List<String> allowed = new java.util.ArrayList<>();
			allowed.add("KEEP_LOCAL");
			allowed.add("KEEP_SERVER");
			if (!conflicts.contains("amount") && !conflicts.contains("pocketId") && !conflicts.contains("type")) {
				allowed.add("MERGE_COMPATIBLE");
			}
			allowed.add("RECREATE_NEW");
			result.setAllowedResolutions(allowed);
			return;
		}

		entryEligibility.requireEligible(userId, existing.getPocketId(), existing.getType());
		entryEligibility.requireEligible(userId,
				op.getPocketId() != null ? op.getPocketId() : existing.getPocketId(),
				op.getTransactionType() != null ? op.getTransactionType() : existing.getType());

		// Reverse old balance effect
		if (existing.getPocketId() != null) {
			BigDecimal oldDelta = calculateBalanceDelta(existing);
			if (oldDelta.compareTo(BigDecimal.ZERO) != 0) {
				pocketService.adjustBalance(existing.getPocketId(), oldDelta.negate());
			}
		}

		// Apply updates
		if (op.getPocketId() != null) {
			existing.setPocketId(op.getPocketId());
		}
		if (op.getAmount() != null) {
			existing.setAmount(op.getAmount());
		}
		if (op.getTransactionType() != null) {
			existing.setType(op.getTransactionType());
		}
		if (op.getMerchantName() != null) {
			existing.setMerchantName(op.getMerchantName());
		}
		if (op.getDescription() != null && op.getMerchantName() == null) {
			existing.setMerchantName(op.getDescription());
		}
		if (op.getCategoryId() != null) {
			existing.setCategoryId(op.getCategoryId());
		}
		if (op.getMetadata() != null || op.getDescription() != null) {
			existing.setMetadata(NoteTags.withDescription(
					op.getMetadata() != null ? op.getMetadata() : existing.getMetadata(),
					op.getDescription()));
		}
		if (op.getTransactionTime() != null) {
			existing.setTransactionTime(op.getTransactionTime());
		}

		existing.setVersion(serverVersion + 1);
		updateById(existing);

		// Apply new balance effect
		if (existing.getPocketId() != null) {
			BigDecimal newDelta = calculateBalanceDelta(existing);
			if (newDelta.compareTo(BigDecimal.ZERO) != 0) {
				pocketService.adjustBalance(existing.getPocketId(), newDelta);
			}
			invalidateSnapshotHistory(userId, existing.getPocketId(), existing.getTransactionTime());
		}

		result.setStatus("SYNCED");
		result.setServerTransactionId(existing.getId());
		result.setServerVersion(existing.getVersion());
		result.setMessage("Transaction updated successfully");
		result.setCurrentServerData(transactionConverter.toDto(existing));
	}

	private void handleSyncDelete(Long userId, TransactionSyncOperationDTO op, TransactionSyncResultDTO result) {
		Transaction existing = null;
		if (op.getServerTransactionId() != null) {
			existing = getById(op.getServerTransactionId());
		}
		if (existing == null && op.getClientId() != null) {
			existing = findByClientId(userId, op.getClientId());
		}

		if (existing == null) {
			// Idempotent delete: if already deleted or doesn't exist, treat as synced
			result.setStatus("SYNCED");
			result.setMessage("Transaction already deleted or does not exist");
			return;
		}

		if (!existing.getUserId().equals(userId)) {
			result.setStatus("FAILED");
			result.setMessage("Transaction does not belong to user");
			return;
		}

		entryEligibility.requireEligible(userId, existing.getPocketId(), existing.getType());
		// Reverse balance effect
		if (existing.getPocketId() != null) {
			BigDecimal delta = calculateBalanceDelta(existing);
			if (delta.compareTo(BigDecimal.ZERO) != 0) {
				pocketService.adjustBalance(existing.getPocketId(), delta.negate());
			}
		}

		removeById(existing.getId());
		invalidateSnapshotHistory(userId, existing.getPocketId(), existing.getTransactionTime());

		result.setStatus("SYNCED");
		result.setServerTransactionId(existing.getId());
		result.setServerVersion(existing.getVersion() != null ? existing.getVersion() + 1 : 2);
		result.setMessage("Transaction deleted successfully");
	}

	private void handleSyncVoid(Long userId, TransactionSyncOperationDTO op, TransactionSyncResultDTO result) {
		Transaction existing = null;
		if (op.getServerTransactionId() != null) {
			existing = getById(op.getServerTransactionId());
		}
		if (existing == null && op.getClientId() != null) {
			existing = findByClientId(userId, op.getClientId());
		}

		if (existing == null) {
			result.setStatus("SYNCED");
			result.setMessage("Transaction not found for void, treated as synced");
			return;
		}

		if (!existing.getUserId().equals(userId)) {
			result.setStatus("FAILED");
			result.setMessage("Transaction does not belong to user");
			return;
		}

		entryEligibility.requireEligible(userId, existing.getPocketId(), existing.getType());
		if (!"voided".equalsIgnoreCase(existing.getStatus())) {
			if (existing.getPocketId() != null) {
				BigDecimal delta = calculateBalanceDelta(existing);
				if (delta.compareTo(BigDecimal.ZERO) != 0) {
					pocketService.adjustBalance(existing.getPocketId(), delta.negate());
				}
			}
			existing.setStatus("voided");
			int newVersion = (existing.getVersion() != null ? existing.getVersion() : 1) + 1;
			existing.setVersion(newVersion);
			updateById(existing);
			invalidateSnapshotHistory(userId, existing.getPocketId(), existing.getTransactionTime());
		}

		result.setStatus("SYNCED");
		result.setServerTransactionId(existing.getId());
		result.setServerVersion(existing.getVersion());
		result.setMessage("Transaction voided successfully");
		result.setCurrentServerData(transactionConverter.toDto(existing));
	}

	private void handleSyncRestore(Long userId, TransactionSyncOperationDTO op, TransactionSyncResultDTO result) {
		Transaction existing = null;
		if (op.getServerTransactionId() != null) {
			existing = getById(op.getServerTransactionId());
		}
		if (existing == null && op.getClientId() != null) {
			existing = findByClientId(userId, op.getClientId());
		}

		if (existing == null) {
			result.setStatus("FAILED");
			result.setMessage("Transaction not found for restore: clientId=" + op.getClientId());
			return;
		}

		if (!existing.getUserId().equals(userId)) {
			result.setStatus("FAILED");
			result.setMessage("Transaction does not belong to user");
			return;
		}

		entryEligibility.requireEligible(userId, existing.getPocketId(), existing.getType());
		if ("voided".equalsIgnoreCase(existing.getStatus()) || "cancelled".equalsIgnoreCase(existing.getStatus())) {
			existing.setStatus("completed");
			if (existing.getPocketId() != null) {
				BigDecimal delta = calculateBalanceDelta(existing);
				if (delta.compareTo(BigDecimal.ZERO) != 0) {
					pocketService.adjustBalance(existing.getPocketId(), delta);
				}
			}
			int newVersion = (existing.getVersion() != null ? existing.getVersion() : 1) + 1;
			existing.setVersion(newVersion);
			updateById(existing);
			invalidateSnapshotHistory(userId, existing.getPocketId(), existing.getTransactionTime());
		}

		result.setStatus("SYNCED");
		result.setServerTransactionId(existing.getId());
		result.setServerVersion(existing.getVersion());
		result.setMessage("Transaction restored successfully");
		result.setCurrentServerData(transactionConverter.toDto(existing));
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public Transaction voidTransaction(Long userId, Long id, String reason) {
		Transaction existing = requireOwned(userId, id);
		if (!"voided".equalsIgnoreCase(existing.getStatus())) {
			BigDecimal oldDelta = calculateBalanceDelta(existing);
			if (oldDelta.compareTo(BigDecimal.ZERO) != 0 && existing.getPocketId() != null) {
				pocketService.adjustBalance(existing.getPocketId(), oldDelta.negate());
			}
			existing.setStatus("voided");
			int newVersion = (existing.getVersion() != null ? existing.getVersion() : 1) + 1;
			existing.setVersion(newVersion);
			updateById(existing);
			invalidateSnapshotHistory(userId, existing.getPocketId(), existing.getTransactionTime());
		}
		return existing;
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public Transaction restoreTransaction(Long userId, Long id, String reason) {
		Transaction existing = requireOwned(userId, id);
		if ("voided".equalsIgnoreCase(existing.getStatus()) || "cancelled".equalsIgnoreCase(existing.getStatus())) {
			existing.setStatus("completed");
			BigDecimal delta = calculateBalanceDelta(existing);
			if (delta.compareTo(BigDecimal.ZERO) != 0 && existing.getPocketId() != null) {
				pocketService.adjustBalance(existing.getPocketId(), delta);
			}
			int newVersion = (existing.getVersion() != null ? existing.getVersion() : 1) + 1;
			existing.setVersion(newVersion);
			updateById(existing);
			invalidateSnapshotHistory(userId, existing.getPocketId(), existing.getTransactionTime());
		}
		return existing;
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public TransactionSyncResultDTO resolveConflict(Long userId, SyncConflictResolutionRequest request) {
		if (request == null) {
			throw new BusinessException("INVALID_REQUEST", "Conflict resolution request cannot be null");
		}

		TransactionSyncResultDTO result = new TransactionSyncResultDTO();
		result.setOperationId(request.getOperationId());
		result.setClientId(request.getClientId());

		Transaction existing = null;
		if (request.getServerTransactionId() != null) {
			existing = getById(request.getServerTransactionId());
		}
		if (existing == null && request.getClientId() != null) {
			existing = findByClientId(userId, request.getClientId());
		}

		String resType = request.getResolutionType() != null ? request.getResolutionType().toUpperCase() : "KEEP_SERVER";

		if ("RECREATE_NEW".equals(resType)) {
			TransactionSyncOperationDTO localData = request.getLocalData();
			if (localData == null) {
				throw new BusinessException("INVALID_PAYLOAD", "Local data payload required to recreate transaction");
			}
			String newClientId = (localData.getClientId() != null ? localData.getClientId() : java.util.UUID.randomUUID().toString())
					+ "-recreated-" + System.currentTimeMillis();
			localData.setClientId(newClientId);
			handleSyncCreate(userId, localData, result);
			result.setMessage("Transaction recreated successfully as new transaction");
			return result;
		}

		if (existing == null) {
			result.setStatus("FAILED");
			result.setMessage("Transaction record not found on server");
			return result;
		}

		if (!existing.getUserId().equals(userId)) {
			result.setStatus("FAILED");
			result.setMessage("Unauthorized: transaction does not belong to user");
			return result;
		}

		// Re-validate optimistic lock: did server state change since preview?
		Integer currentVersion = existing.getVersion() != null ? existing.getVersion() : 1;
		if (request.getExpectedServerVersion() != null && !request.getExpectedServerVersion().equals(currentVersion)) {
			result.setStatus("CONFLICT");
			result.setServerTransactionId(existing.getId());
			result.setServerVersion(currentVersion);
			result.setMessage("Server state changed after preview was generated (version " + currentVersion + "). Please review updated state.");
			result.setCurrentServerData(transactionConverter.toDto(existing));
			result.setConflictReason("STALE_PREVIEW");
			result.setAllowedResolutions(List.of("KEEP_LOCAL", "KEEP_SERVER", "RECREATE_NEW"));
			return result;
		}

		switch (resType) {
			case "KEEP_SERVER" -> {
				result.setStatus("SYNCED");
				result.setServerTransactionId(existing.getId());
				result.setServerVersion(currentVersion);
				result.setMessage("Server version retained");
				result.setCurrentServerData(transactionConverter.toDto(existing));
			}
			case "KEEP_LOCAL" -> {
				TransactionSyncOperationDTO localData = request.getLocalData();
				if (localData == null) {
					throw new BusinessException("INVALID_PAYLOAD", "Local data payload required for KEEP_LOCAL");
				}
				entryEligibility.requireEligible(userId,
						localData.getPocketId() != null ? localData.getPocketId() : existing.getPocketId(),
						localData.getTransactionType() != null ? localData.getTransactionType() : existing.getType());
				entryEligibility.requireEligible(userId, existing.getPocketId(), existing.getType());

				// Reverse old balance effect
				if (existing.getPocketId() != null) {
					BigDecimal oldDelta = calculateBalanceDelta(existing);
					if (oldDelta.compareTo(BigDecimal.ZERO) != 0) {
						pocketService.adjustBalance(existing.getPocketId(), oldDelta.negate());
					}
				}

				// Apply local changes
				if (localData.getPocketId() != null) {
					existing.setPocketId(localData.getPocketId());
				}
				if (localData.getAmount() != null) {
					existing.setAmount(localData.getAmount());
				}
				if (localData.getTransactionType() != null) {
					existing.setType(localData.getTransactionType());
				}
				if (localData.getMerchantName() != null) {
					existing.setMerchantName(localData.getMerchantName());
				}
				if (localData.getCategoryId() != null) {
					existing.setCategoryId(localData.getCategoryId());
				}
				if (localData.getTransactionTime() != null) {
					existing.setTransactionTime(localData.getTransactionTime());
				}
				if (localData.getMetadata() != null || localData.getDescription() != null) {
					existing.setMetadata(NoteTags.withDescription(
							localData.getMetadata() != null ? localData.getMetadata() : existing.getMetadata(),
							localData.getDescription()));
				}

				int nextVersion = currentVersion + 1;
				existing.setVersion(nextVersion);
				updateById(existing);

				// Apply new balance effect
				if (existing.getPocketId() != null) {
					BigDecimal newDelta = calculateBalanceDelta(existing);
					if (newDelta.compareTo(BigDecimal.ZERO) != 0) {
						pocketService.adjustBalance(existing.getPocketId(), newDelta);
					}
					invalidateSnapshotHistory(userId, existing.getPocketId(), existing.getTransactionTime());
				}

				result.setStatus("SYNCED");
				result.setServerTransactionId(existing.getId());
				result.setServerVersion(nextVersion);
				result.setMessage("Local version applied successfully");
				result.setCurrentServerData(transactionConverter.toDto(existing));
			}
			case "MERGE_COMPATIBLE" -> {
				entryEligibility.requireEligible(userId, existing.getPocketId(), existing.getType());
				TransactionSyncOperationDTO localData = request.getLocalData();
				if (localData == null) {
					throw new BusinessException("INVALID_PAYLOAD", "Local data payload required for MERGE_COMPATIBLE");
				}

				if (localData.getMerchantName() != null) {
					existing.setMerchantName(localData.getMerchantName());
				}
				if (localData.getCategoryId() != null) {
					existing.setCategoryId(localData.getCategoryId());
				}
				if (localData.getMetadata() != null || localData.getDescription() != null) {
					existing.setMetadata(NoteTags.withDescription(
							localData.getMetadata() != null ? localData.getMetadata() : existing.getMetadata(),
							localData.getDescription()));
				}

				int nextVersion = currentVersion + 1;
				existing.setVersion(nextVersion);
				updateById(existing);

				result.setStatus("SYNCED");
				result.setServerTransactionId(existing.getId());
				result.setServerVersion(nextVersion);
				result.setMessage("Compatible fields merged successfully");
				result.setCurrentServerData(transactionConverter.toDto(existing));
			}
			default -> {
				result.setStatus("FAILED");
				result.setMessage("Unknown resolution type: " + resType);
			}
		}

		return result;
	}

	private Transaction requireOwned(Long userId, Long id) {
		Transaction entity = getById(id);
		if (entity == null || !entity.getUserId().equals(userId)) {
			throw new BusinessException("TRANSACTION_NOT_FOUND", "Transaction not found: " + id);
		}
		entryEligibility.requireEligible(userId, entity.getPocketId(), entity.getType());
		return entity;
	}

	/**
	 * Computes the pocket balance delta from this transaction.
	 * Income increases balance (+), Expense decreases balance (-), Transfer decreases source pocket (-).
	 * If status is not 'completed', delta is 0.
	 */
	private BigDecimal calculateBalanceDelta(Transaction tx) {
		if (tx == null || tx.getAmount() == null) {
			return BigDecimal.ZERO;
		}
		String status = tx.getStatus();
		if (status != null && !status.equalsIgnoreCase("completed")) {
			return BigDecimal.ZERO;
		}

		String type = tx.getType();
		if (type == null) {
			return BigDecimal.ZERO;
		}

		return switch (type.toLowerCase()) {
			case "income" -> tx.getAmount();
			case "expense", "transfer" -> tx.getAmount().negate();
			default -> BigDecimal.ZERO;
		};
	}
}
