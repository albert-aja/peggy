package com.peggy.business.dataquality.checker;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.business.dataquality.dto.DataQualityFindingDTO;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.mapper.PocketMapper;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transaction.mapper.TransactionMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.time.Duration;
import java.time.LocalDateTime;
import java.util.*;

/**
 * Validates transaction record completeness, category assignment, entity foreign key integrity,
 * and detects possible duplicate entries.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class TransactionQualityChecker implements DataQualityChecker {

	private final TransactionMapper transactionMapper;
	private final PocketMapper pocketMapper;
	private final ObjectMapper objectMapper;

	@Override
	public String getCheckCode() {
		return "TRANSACTION_QUALITY";
	}

	@Override
	public String getDescription() {
		return "Detects uncategorized transactions, possible duplicates, invalid amounts, and orphaned records.";
	}

	@Override
	public List<DataQualityFindingDTO> runCheck(String scopeType, Long scopeId, Long userId) {
		List<DataQualityFindingDTO> findings = new ArrayList<>();

		LambdaQueryWrapper<Transaction> wrapper = new LambdaQueryWrapper<>();
		if (userId != null) {
			wrapper.eq(Transaction::getUserId, userId);
		}
		if ("POCKET".equalsIgnoreCase(scopeType) && scopeId != null) {
			wrapper.eq(Transaction::getPocketId, scopeId);
		}

		// Only check active transactions, limit window or bounded batch to avoid huge memory spikes
		wrapper.orderByDesc(Transaction::getTransactionTime).last("LIMIT 1000");
		List<Transaction> transactions = transactionMapper.selectList(wrapper);

		if (transactions.isEmpty()) {
			return findings;
		}

		// Cache pockets for existence check
		Set<Long> knownPocketIds = new HashSet<>();
		List<Pocket> pockets = pocketMapper.selectList(null);
		if (pockets != null) {
			for (Pocket p : pockets) {
				if (p.getId() != null) {
					knownPocketIds.add(p.getId());
				}
			}
		}

		// Check 1: Incomplete fields & Missing categories & Orphaned pockets
		for (Transaction tx : transactions) {
			// Missing category on income / expense
			if (("income".equalsIgnoreCase(tx.getType()) || "expense".equalsIgnoreCase(tx.getType()))
					&& tx.getCategoryId() == null) {
				String dedup = "TX_MISSING_CAT_" + tx.getId();
				findings.add(DataQualityFindingDTO.builder()
						.issueCode("TX_MISSING_CATEGORY")
						.severity("LOW")
						.scopeType("USER")
						.scopeId(tx.getPocketId())
						.userId(tx.getUserId())
						.resourceType("TRANSACTION")
						.resourceId(String.valueOf(tx.getId()))
						.deduplicationKey(dedup)
						.title("Uncategorized Transaction")
						.description(String.format("Transaction #%d (%.2f %s) has no category assigned.",
								tx.getId(), tx.getAmount() != null ? tx.getAmount() : BigDecimal.ZERO, tx.getType()))
						.details(createJsonDetails("transactionId", tx.getId(), "amount", tx.getAmount(), "type", tx.getType(), "merchant", tx.getMerchantName()))
						.build());
			}

			// Invalid amount (non-positive)
			if (tx.getAmount() == null || tx.getAmount().compareTo(BigDecimal.ZERO) <= 0) {
				String dedup = "TX_INVALID_AMT_" + tx.getId();
				findings.add(DataQualityFindingDTO.builder()
						.issueCode("TX_INVALID_AMOUNT")
						.severity("HIGH")
						.scopeType("USER")
						.scopeId(tx.getPocketId())
						.userId(tx.getUserId())
						.resourceType("TRANSACTION")
						.resourceId(String.valueOf(tx.getId()))
						.deduplicationKey(dedup)
						.title("Invalid Transaction Amount")
						.description(String.format("Transaction #%d has invalid or zero amount: %s", tx.getId(), tx.getAmount()))
						.details(createJsonDetails("transactionId", tx.getId(), "amount", tx.getAmount(), "status", tx.getStatus()))
						.build());
			}

			// Orphaned pocket
			if (tx.getPocketId() == null || !knownPocketIds.contains(tx.getPocketId())) {
				String dedup = "TX_ORPHAN_POCKET_" + tx.getId();
				findings.add(DataQualityFindingDTO.builder()
						.issueCode("TX_ORPHANED_POCKET")
						.severity("CRITICAL")
						.scopeType("USER")
						.scopeId(tx.getPocketId())
						.userId(tx.getUserId())
						.resourceType("TRANSACTION")
						.resourceId(String.valueOf(tx.getId()))
						.deduplicationKey(dedup)
						.title("Transaction References Missing Pocket")
						.description(String.format("Transaction #%d references pocket ID %s which does not exist.", tx.getId(), tx.getPocketId()))
						.details(createJsonDetails("transactionId", tx.getId(), "pocketId", tx.getPocketId()))
						.build());
			}
		}

		// Check 2: Possible duplicate transactions
		// Group transactions by (userId, pocketId, roundedAmount, type)
		Map<String, List<Transaction>> grouped = new HashMap<>();
		for (Transaction tx : transactions) {
			if (tx.getAmount() == null || tx.getPocketId() == null) continue;
			if ("voided".equalsIgnoreCase(tx.getStatus()) || "cancelled".equalsIgnoreCase(tx.getStatus())) continue;

			String key = String.format("%d_%d_%s_%s",
					tx.getUserId(),
					tx.getPocketId(),
					tx.getAmount().stripTrailingZeros().toPlainString(),
					tx.getType() != null ? tx.getType().toLowerCase() : "");
			grouped.computeIfAbsent(key, k -> new ArrayList<>()).add(tx);
		}

		for (Map.Entry<String, List<Transaction>> entry : grouped.entrySet()) {
			List<Transaction> candidates = entry.getValue();
			if (candidates.size() < 2) continue;

			// Compare pairs for close timestamps (within 24 hours) or matching merchant/executionKey
			for (int i = 0; i < candidates.size(); i++) {
				Transaction a = candidates.get(i);
				for (int j = i + 1; j < candidates.size(); j++) {
					Transaction b = candidates.get(j);

					boolean closeTime = false;
					long diffMinutes = 0;
					if (a.getTransactionTime() != null && b.getTransactionTime() != null) {
						diffMinutes = Math.abs(Duration.between(a.getTransactionTime(), b.getTransactionTime()).toMinutes());
						if (diffMinutes <= 1440) { // within 24 hours
							closeTime = true;
						}
					} else {
						closeTime = true;
					}

					boolean sameMerchant = (a.getMerchantName() != null && a.getMerchantName().equalsIgnoreCase(b.getMerchantName()))
							|| (a.getMerchantNormalized() != null && a.getMerchantNormalized().equalsIgnoreCase(b.getMerchantNormalized()));

					if (closeTime) {
						long primaryId = Math.min(a.getId(), b.getId());
						long duplicateId = Math.max(a.getId(), b.getId());
						String dedup = "TX_DUP_" + primaryId + "_" + duplicateId;

						String matchReason = sameMerchant
								? String.format("Same pocket, identical amount (%.2f), same merchant ('%s'), logged within %d minutes.",
								a.getAmount(), a.getMerchantName(), diffMinutes)
								: String.format("Same pocket, identical amount (%.2f), logged within %d minutes.",
								a.getAmount(), diffMinutes);

						findings.add(DataQualityFindingDTO.builder()
								.issueCode("TX_POSSIBLE_DUPLICATE")
								.severity("MEDIUM")
								.scopeType("USER")
								.scopeId(a.getPocketId())
								.userId(a.getUserId())
								.resourceType("TRANSACTION")
								.resourceId(String.valueOf(duplicateId))
								.deduplicationKey(dedup)
								.title("Possible Duplicate Transaction")
								.description(String.format("Transaction #%d appears to duplicate Transaction #%d: %s", duplicateId, primaryId, matchReason))
								.details(createJsonDetails(
										"primaryTransactionId", primaryId,
										"duplicateTransactionId", duplicateId,
										"pocketId", a.getPocketId(),
										"amount", a.getAmount(),
										"timeDifferenceMinutes", diffMinutes,
										"merchantName", a.getMerchantName(),
										"reason", matchReason))
								.build());
					}
				}
			}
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
