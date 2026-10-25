package com.peggy.business.dataquality.checker;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.business.dataquality.dto.DataQualityFindingDTO;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transaction.mapper.TransactionMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import java.time.Duration;
import java.time.LocalDateTime;
import java.util.*;

/**
 * Checks offline batch synchronization health, identifying unconfirmed pending syncs,
 * version collision thrashing, and prolonged synchronization lags.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class OfflineSyncHealthChecker implements DataQualityChecker {

	private final TransactionMapper transactionMapper;
	private final ObjectMapper objectMapper;

	private static final long STALE_PENDING_SYNC_MINUTES = 30L;

	@Override
	public String getCheckCode() {
		return "OFFLINE_SYNC_HEALTH";
	}

	@Override
	public String getDescription() {
		return "Detects unconfirmed pending synchronization items, stale client outbox states, and sync conflicts.";
	}

	@Override
	public List<DataQualityFindingDTO> runCheck(String scopeType, Long scopeId, Long userId) {
		List<DataQualityFindingDTO> findings = new ArrayList<>();

		LocalDateTime now = LocalDateTime.now();
		LocalDateTime cutoff = now.minusMinutes(STALE_PENDING_SYNC_MINUTES);

		// 1. Check for transactions with status 'pending' created more than 30 minutes ago
		LambdaQueryWrapper<Transaction> pendingWrapper = new LambdaQueryWrapper<>();
		if (userId != null) {
			pendingWrapper.eq(Transaction::getUserId, userId);
		}
		if ("POCKET".equalsIgnoreCase(scopeType) && scopeId != null) {
			pendingWrapper.eq(Transaction::getPocketId, scopeId);
		}
		pendingWrapper.eq(Transaction::getStatus, "pending")
				.le(Transaction::getCreateTime, cutoff)
				.orderByDesc(Transaction::getCreateTime)
				.last("LIMIT 50");

		List<Transaction> pendingTxs = transactionMapper.selectList(pendingWrapper);
		for (Transaction tx : pendingTxs) {
			long ageMinutes = tx.getCreateTime() != null ? Duration.between(tx.getCreateTime(), now).toMinutes() : 0;
			String dedup = "SYNC_PENDING_STALE_" + tx.getId();

			findings.add(DataQualityFindingDTO.builder()
					.issueCode("SYNC_PENDING_STALE")
					.severity("MEDIUM")
					.scopeType("USER")
					.scopeId(tx.getPocketId())
					.userId(tx.getUserId())
					.resourceType("TRANSACTION")
					.resourceId(String.valueOf(tx.getId()))
					.deduplicationKey(dedup)
					.title("Stale Pending Offline Transaction")
					.description(String.format("Transaction #%d has remained in 'pending' status for %d minutes without confirmation.",
							tx.getId(), ageMinutes))
					.details(createJsonDetails("transactionId", tx.getId(), "clientId", tx.getClientId(),
							"amount", tx.getAmount(), "ageMinutes", ageMinutes, "source", tx.getSource()))
					.build());
		}

		// 2. Check for version thrashing / conflict collisions (version > 5)
		LambdaQueryWrapper<Transaction> conflictWrapper = new LambdaQueryWrapper<>();
		if (userId != null) {
			conflictWrapper.eq(Transaction::getUserId, userId);
		}
		if ("POCKET".equalsIgnoreCase(scopeType) && scopeId != null) {
			conflictWrapper.eq(Transaction::getPocketId, scopeId);
		}
		conflictWrapper.ge(Transaction::getVersion, 5)
				.isNotNull(Transaction::getClientId)
				.orderByDesc(Transaction::getUpdateTime)
				.last("LIMIT 20");

		List<Transaction> highVersionTxs = transactionMapper.selectList(conflictWrapper);
		for (Transaction tx : highVersionTxs) {
			String dedup = "SYNC_CONFLICT_THRASH_" + tx.getId();
			findings.add(DataQualityFindingDTO.builder()
					.issueCode("SYNC_CONFLICT_THRASHING")
					.severity("LOW")
					.scopeType("USER")
					.scopeId(tx.getPocketId())
					.userId(tx.getUserId())
					.resourceType("TRANSACTION")
					.resourceId(String.valueOf(tx.getId()))
					.deduplicationKey(dedup)
					.title("High Sync Version Mutation Count")
					.description(String.format("Transaction #%d has been updated %d times via client sync operations.",
							tx.getId(), tx.getVersion()))
					.details(createJsonDetails("transactionId", tx.getId(), "clientId", tx.getClientId(), "version", tx.getVersion()))
					.build());
		}

		return findings;
	}

	private String createJsonDetails(Object... keyValues) {
		try {
			Map<String, Object> map = new LinkedHashMap<>();
			for (int i = 0; i < keyValues.length; i += 2) {
				if (i + 1 < keyValues.length) {
					map.put(String.valueOf(keyValues[i]), keyValues[i + 1]);
				}
			}
			return objectMapper.writeValueAsString(map);
		} catch (Exception e) {
			return "{}";
		}
	}
}
