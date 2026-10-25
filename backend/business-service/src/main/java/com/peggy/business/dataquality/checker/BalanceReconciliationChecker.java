package com.peggy.business.dataquality.checker;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.business.dataquality.dto.DataQualityFindingDTO;
import com.peggy.business.historicalbalance.entity.PocketOpeningBalance;
import com.peggy.business.historicalbalance.service.HistoricalBalanceService;
import com.peggy.business.historicalbalance.service.PocketOpeningBalanceService;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.mapper.PocketMapper;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transaction.mapper.TransactionMapper;
import com.peggy.business.transfer.entity.Transfer;
import com.peggy.business.transfer.mapper.TransferMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.*;

/**
 * Independently reconstructs pocket balances from opening balances, transactions, and transfers
 * using Peggy's canonical financial calculation engine, detecting any arithmetic discrepancy
 * with the stored pocket balance. Never mutates balances.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class BalanceReconciliationChecker implements DataQualityChecker {

	private final PocketMapper pocketMapper;
	private final PocketOpeningBalanceService openingBalanceService;
	private final HistoricalBalanceService historicalBalanceService;
	private final TransactionMapper transactionMapper;
	private final TransferMapper transferMapper;
	private final ObjectMapper objectMapper;

	@Override
	public String getCheckCode() {
		return "BALANCE_RECONCILIATION";
	}

	@Override
	public String getDescription() {
		return "Validates stored pocket balances against independent transaction and transfer aggregations.";
	}

	@Override
	public List<DataQualityFindingDTO> runCheck(String scopeType, Long scopeId, Long userId) {
		List<DataQualityFindingDTO> findings = new ArrayList<>();

		LambdaQueryWrapper<Pocket> wrapper = new LambdaQueryWrapper<>();
		if (userId != null) {
			wrapper.eq(Pocket::getUserId, userId);
		}
		if ("POCKET".equalsIgnoreCase(scopeType) && scopeId != null) {
			wrapper.eq(Pocket::getId, scopeId);
		}

		List<Pocket> pockets = pocketMapper.selectList(wrapper);
		if (pockets.isEmpty()) {
			return findings;
		}

		LocalDate today = LocalDate.now();

		for (Pocket pocket : pockets) {
			BigDecimal storedBalance = pocket.getBalance() != null ? pocket.getBalance() : BigDecimal.ZERO;

			// 1. Locate opening balance effective on or before today
			Optional<PocketOpeningBalance> openingOpt = openingBalanceService.findValidOpeningBalance(pocket.getId(), today);
			BigDecimal baseBalance = BigDecimal.ZERO;
			LocalDateTime startTime = null;

			if (openingOpt.isPresent()) {
				PocketOpeningBalance opening = openingOpt.get();
				baseBalance = opening.getAmount() != null ? opening.getAmount() : BigDecimal.ZERO;
				startTime = opening.getEffectiveDate().atStartOfDay();
			}

			// 2. Aggregate all completed transactions since startTime (or all time if no opening balance)
			LambdaQueryWrapper<Transaction> txWrapper = new LambdaQueryWrapper<>();
			txWrapper.eq(Transaction::getPocketId, pocket.getId())
					.eq(Transaction::getStatus, "completed");
			if (startTime != null) {
				txWrapper.gt(Transaction::getTransactionTime, startTime);
			}
			List<Transaction> txs = transactionMapper.selectList(txWrapper);

			BigDecimal netTx = BigDecimal.ZERO;
			for (Transaction tx : txs) {
				netTx = netTx.add(historicalBalanceService.calculateTransactionEffect(pocket, tx));
			}

			// 3. Aggregate all transfers involving this pocket
			LambdaQueryWrapper<Transfer> transferWrapper = new LambdaQueryWrapper<>();
			transferWrapper.and(w -> w.eq(Transfer::getFromPocketId, pocket.getId())
					.or().eq(Transfer::getToPocketId, pocket.getId()));
			if (startTime != null) {
				transferWrapper.gt(Transfer::getCreateTime, startTime);
			}
			List<Transfer> transfers = transferMapper.selectList(transferWrapper);

			BigDecimal netTransfers = BigDecimal.ZERO;
			for (Transfer transfer : transfers) {
				netTransfers = netTransfers.add(historicalBalanceService.calculateTransferEffect(pocket, transfer));
			}

			// 4. Calculate independently reconstructed balance
			BigDecimal expectedBalance = baseBalance.add(netTx).add(netTransfers);
			BigDecimal discrepancy = storedBalance.subtract(expectedBalance);

			// Discrepancy threshold: compare with zero (allowing for cents or exact precision)
			if (discrepancy.compareTo(BigDecimal.ZERO) != 0) {
				String dedup = "BALANCE_DISC_" + pocket.getId();
				String currency = pocket.getCurrency() != null ? pocket.getCurrency() : "IDR";

				String description = String.format(Locale.US,
						"Pocket '%s' (#%d) balance mismatch: Stored balance is %s %.2f, but reconstructed balance is %s %.2f (Discrepancy: %s %.2f).",
						pocket.getName(), pocket.getId(), currency, storedBalance, currency, expectedBalance, currency, discrepancy);

				String details = createJsonDetails(
						"pocketId", pocket.getId(),
						"pocketName", pocket.getName(),
						"pocketType", pocket.getType(),
						"currency", currency,
						"storedBalance", storedBalance,
						"reconstructedBalance", expectedBalance,
						"discrepancy", discrepancy,
						"openingBalance", baseBalance,
						"openingDate", openingOpt.map(o -> o.getEffectiveDate() != null ? o.getEffectiveDate().toString() : null).orElse(null),
						"transactionCount", txs.size(),
						"netTransactionEffect", netTx,
						"transferCount", transfers.size(),
						"netTransferEffect", netTransfers,
						"calculationTimestamp", LocalDateTime.now().toString());

				findings.add(DataQualityFindingDTO.builder()
						.issueCode("BALANCE_DISCREPANCY")
						.severity(discrepancy.abs().compareTo(BigDecimal.valueOf(1000000)) > 0 ? "CRITICAL" : "HIGH")
						.scopeType("POCKET")
						.scopeId(pocket.getId())
						.userId(pocket.getUserId())
						.resourceType("POCKET")
						.resourceId(String.valueOf(pocket.getId()))
						.deduplicationKey(dedup)
						.title("Pocket Balance Reconciliation Discrepancy")
						.description(description)
						.details(details)
						.build());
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
