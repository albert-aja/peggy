package com.peggy.business.historicalbalance.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.historicalbalance.dto.*;
import com.peggy.business.historicalbalance.entity.PocketBalanceSnapshot;
import com.peggy.business.historicalbalance.entity.PocketOpeningBalance;
import com.peggy.business.historicalbalance.service.BalanceSnapshotService;
import com.peggy.business.historicalbalance.service.HistoricalBalanceService;
import com.peggy.business.historicalbalance.service.PocketOpeningBalanceService;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transaction.mapper.TransactionMapper;
import com.peggy.business.transfer.entity.Transfer;
import com.peggy.business.transfer.mapper.TransferMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.YearMonth;
import java.util.*;
import java.util.stream.Collectors;

/**
 * Implementation of {@link HistoricalBalanceService}.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class HistoricalBalanceServiceImpl implements HistoricalBalanceService {

	private final PocketService pocketService;
	private final PocketOpeningBalanceService openingBalanceService;
	private final BalanceSnapshotService snapshotService;
	private final TransactionMapper transactionMapper;
	private final TransferMapper transferMapper;

	private LocalDate nowInUserZone() {
		return LocalDate.now(com.peggy.business.common.timezone.TimezoneContext.getZoneId());
	}

	@Override
	public HistoricalBalanceDTO getHistoricalBalance(Long userId, Long pocketId, LocalDate date) {
		Pocket pocket = validatePocketOwned(userId, pocketId);
		if (date == null) {
			date = nowInUserZone();
		}

		LocalDateTime endOfDay = date.atTime(LocalTime.MAX);

		// 1. Determine active opening balance at or before requested date
		Optional<PocketOpeningBalance> openingOpt = openingBalanceService.findValidOpeningBalance(pocketId, date);

		// 2. Determine earliest recorded activity date for coverage status
		LocalDate earliestDate = findEarliestRecordedDate(pocket, openingOpt);
		HistoricalCoverageStatus coverageStatus;
		if (earliestDate != null && date.isBefore(earliestDate) && openingOpt.isEmpty()) {
			return HistoricalBalanceDTO.builder()
					.pocketId(pocketId)
					.pocketName(pocket.getName())
					.pocketType(pocket.getType())
					.date(date)
					.balance(BigDecimal.ZERO)
					.currency(pocket.getCurrency() != null ? pocket.getCurrency() : "IDR")
					.coverageStatus(HistoricalCoverageStatus.UNAVAILABLE)
					.reconstructionPending(snapshotService.hasPendingReconstruction(pocketId))
					.notes("Requested date precedes earliest recorded starting point.")
					.build();
		} else if (openingOpt.isPresent()) {
			coverageStatus = HistoricalCoverageStatus.COMPLETE;
		} else {
			coverageStatus = HistoricalCoverageStatus.RECONSTRUCTED_PARTIAL;
		}

		// 3. Find nearest valid non-stale snapshot at or before date
		Optional<PocketBalanceSnapshot> snapshotOpt = snapshotService.findNearestValidSnapshot(pocketId, date);

		BigDecimal baseBalance = BigDecimal.ZERO;
		LocalDateTime replayStartTime = null;

		if (snapshotOpt.isPresent()) {
			PocketBalanceSnapshot snapshot = snapshotOpt.get();
			// Check if opening balance is newer than snapshot
			if (openingOpt.isPresent() && openingOpt.get().getEffectiveDate().isAfter(snapshot.getSnapshotDate())) {
				PocketOpeningBalance opening = openingOpt.get();
				baseBalance = opening.getAmount() != null ? opening.getAmount() : BigDecimal.ZERO;
				replayStartTime = opening.getEffectiveDate().atStartOfDay();
			} else {
				baseBalance = snapshot.getBalance() != null ? snapshot.getBalance() : BigDecimal.ZERO;
				replayStartTime = snapshot.getSnapshotDate().atTime(LocalTime.MAX);
			}
		} else if (openingOpt.isPresent()) {
			PocketOpeningBalance opening = openingOpt.get();
			baseBalance = opening.getAmount() != null ? opening.getAmount() : BigDecimal.ZERO;
			replayStartTime = opening.getEffectiveDate().atStartOfDay();
		}

		// 4. Load transactions and transfers after checkpoint through end of date
		BigDecimal netTxEffects = calculateNetTransactions(pocket, replayStartTime, endOfDay);
		BigDecimal netTransferEffects = calculateNetTransfers(pocket, replayStartTime, endOfDay);

		BigDecimal endOfDayBalance = baseBalance.add(netTxEffects).add(netTransferEffects);
		boolean reconstructionPending = snapshotService.hasPendingReconstruction(pocketId);

		return HistoricalBalanceDTO.builder()
				.pocketId(pocketId)
				.pocketName(pocket.getName())
				.pocketType(pocket.getType())
				.date(date)
				.balance(endOfDayBalance)
				.currency(pocket.getCurrency() != null ? pocket.getCurrency() : "IDR")
				.coverageStatus(coverageStatus)
				.reconstructionPending(reconstructionPending)
				.build();
	}

	@Override
	public HistoricalBalanceSeriesResponseDTO getHistoricalSeries(
			Long userId, Long pocketId, LocalDate from, LocalDate to, String interval) {
		Pocket pocket = validatePocketOwned(userId, pocketId);

		if (from == null) {
			from = nowInUserZone().minusDays(30);
		}
		if (to == null) {
			to = nowInUserZone();
		}
		if (from.isAfter(to)) {
			throw new BusinessException("INVALID_DATE_RANGE", "'from' date cannot be after 'to' date");
		}
		if (from.plusDays(1826).isBefore(to)) {
			throw new BusinessException("RANGE_TOO_LARGE", "Maximum range is 5 years");
		}

		String normalizedInterval = interval != null ? interval.trim().toLowerCase() : "day";
		List<LocalDate> datePoints = generateSeriesDates(from, to, normalizedInterval);

		List<HistoricalBalanceSeriesPointDTO> points = new ArrayList<>(datePoints.size());
		BigDecimal previousBalance = null;
		HistoricalCoverageStatus overallCoverage = HistoricalCoverageStatus.COMPLETE;

		for (LocalDate d : datePoints) {
			HistoricalBalanceDTO balDto = getHistoricalBalance(userId, pocketId, d);
			if (balDto.getCoverageStatus() == HistoricalCoverageStatus.UNAVAILABLE) {
				overallCoverage = HistoricalCoverageStatus.UNAVAILABLE;
			} else if (balDto.getCoverageStatus() == HistoricalCoverageStatus.RECONSTRUCTED_PARTIAL
					&& overallCoverage != HistoricalCoverageStatus.UNAVAILABLE) {
				overallCoverage = HistoricalCoverageStatus.RECONSTRUCTED_PARTIAL;
			}

			BigDecimal netChange = previousBalance != null ? balDto.getBalance().subtract(previousBalance) : BigDecimal.ZERO;
			previousBalance = balDto.getBalance();

			points.add(HistoricalBalanceSeriesPointDTO.builder()
					.date(d)
					.balance(balDto.getBalance())
					.currency(balDto.getCurrency())
					.coverageStatus(balDto.getCoverageStatus())
					.netChange(netChange)
					.build());
		}

		BigDecimal startBal = !points.isEmpty() ? points.get(0).getBalance() : BigDecimal.ZERO;
		BigDecimal endBal = !points.isEmpty() ? points.get(points.size() - 1).getBalance() : BigDecimal.ZERO;
		BigDecimal totalNetChange = endBal.subtract(startBal);
		BigDecimal pctChange = BigDecimal.ZERO;
		if (startBal.compareTo(BigDecimal.ZERO) != 0) {
			pctChange = totalNetChange.divide(startBal.abs(), 4, RoundingMode.HALF_UP).multiply(BigDecimal.valueOf(100));
		}

		return HistoricalBalanceSeriesResponseDTO.builder()
				.pocketId(pocketId)
				.pocketName(pocket.getName())
				.currency(pocket.getCurrency() != null ? pocket.getCurrency() : "IDR")
				.from(from)
				.to(to)
				.interval(normalizedInterval)
				.startingBalance(startBal)
				.endingBalance(endBal)
				.netChange(totalNetChange)
				.percentageChange(pctChange)
				.overallCoverage(overallCoverage)
				.reconstructionPending(snapshotService.hasPendingReconstruction(pocketId))
				.series(points)
				.build();
	}

	@Override
	public CombinedHistoricalBalanceDTO getCombinedHistoricalBalance(Long userId, LocalDate date) {
		if (date == null) {
			date = nowInUserZone();
		}
		List<Pocket> userPockets = pocketService.listByUserId(userId);
		if (userPockets == null || userPockets.isEmpty()) {
			return CombinedHistoricalBalanceDTO.builder()
					.date(date)
					.balancesByCurrency(Collections.emptyList())
					.totalPockets(0)
					.overallCoverage(HistoricalCoverageStatus.COMPLETE)
					.reconstructionPending(false)
					.build();
		}

		Map<String, List<HistoricalBalanceDTO>> byCurrency = new HashMap<>();
		boolean pendingReconstruction = false;
		HistoricalCoverageStatus overallCoverage = HistoricalCoverageStatus.COMPLETE;

		for (Pocket pocket : userPockets) {
			HistoricalBalanceDTO dto = getHistoricalBalance(userId, pocket.getId(), date);
			if (dto.isReconstructionPending()) {
				pendingReconstruction = true;
			}
			if (dto.getCoverageStatus() == HistoricalCoverageStatus.UNAVAILABLE) {
				overallCoverage = HistoricalCoverageStatus.UNAVAILABLE;
			} else if (dto.getCoverageStatus() == HistoricalCoverageStatus.RECONSTRUCTED_PARTIAL
					&& overallCoverage != HistoricalCoverageStatus.UNAVAILABLE) {
				overallCoverage = HistoricalCoverageStatus.RECONSTRUCTED_PARTIAL;
			}
			String currency = dto.getCurrency() != null ? dto.getCurrency().toUpperCase() : "IDR";
			byCurrency.computeIfAbsent(currency, k -> new ArrayList<>()).add(dto);
		}

		List<CurrencyBalanceDTO> currencyBalances = new ArrayList<>();
		for (Map.Entry<String, List<HistoricalBalanceDTO>> entry : byCurrency.entrySet()) {
			BigDecimal sum = BigDecimal.ZERO;
			for (HistoricalBalanceDTO pBal : entry.getValue()) {
				sum = sum.add(pBal.getBalance() != null ? pBal.getBalance() : BigDecimal.ZERO);
			}
			currencyBalances.add(CurrencyBalanceDTO.builder()
					.currency(entry.getKey())
					.totalBalance(sum)
					.pocketBalances(entry.getValue())
					.build());
		}

		return CombinedHistoricalBalanceDTO.builder()
				.date(date)
				.balancesByCurrency(currencyBalances)
				.totalPockets(userPockets.size())
				.overallCoverage(overallCoverage)
				.reconstructionPending(pendingReconstruction)
				.build();
	}

	@Override
	public HistoricalBalanceSeriesResponseDTO getCombinedHistoricalSeries(
			Long userId, LocalDate from, LocalDate to, String interval) {
		if (from == null) from = nowInUserZone().minusDays(30);
		if (to == null) to = nowInUserZone();
		if (from.isAfter(to)) throw new BusinessException("INVALID_DATE_RANGE", "'from' date cannot be after 'to' date");

		String normalizedInterval = interval != null ? interval.trim().toLowerCase() : "day";
		List<LocalDate> datePoints = generateSeriesDates(from, to, normalizedInterval);

		List<HistoricalBalanceSeriesPointDTO> points = new ArrayList<>(datePoints.size());
		BigDecimal previousBalance = null;
		HistoricalCoverageStatus overallCoverage = HistoricalCoverageStatus.COMPLETE;
		boolean reconstructionPending = false;
		String primaryCurrency = "IDR";

		for (LocalDate d : datePoints) {
			CombinedHistoricalBalanceDTO comb = getCombinedHistoricalBalance(userId, d);
			if (comb.isReconstructionPending()) reconstructionPending = true;
			if (comb.getOverallCoverage() == HistoricalCoverageStatus.UNAVAILABLE) {
				overallCoverage = HistoricalCoverageStatus.UNAVAILABLE;
			} else if (comb.getOverallCoverage() == HistoricalCoverageStatus.RECONSTRUCTED_PARTIAL
					&& overallCoverage != HistoricalCoverageStatus.UNAVAILABLE) {
				overallCoverage = HistoricalCoverageStatus.RECONSTRUCTED_PARTIAL;
			}

			BigDecimal primaryTotal = BigDecimal.ZERO;
			if (!comb.getBalancesByCurrency().isEmpty()) {
				primaryCurrency = comb.getBalancesByCurrency().get(0).getCurrency();
				primaryTotal = comb.getBalancesByCurrency().get(0).getTotalBalance();
			}

			BigDecimal netChange = previousBalance != null ? primaryTotal.subtract(previousBalance) : BigDecimal.ZERO;
			previousBalance = primaryTotal;

			points.add(HistoricalBalanceSeriesPointDTO.builder()
					.date(d)
					.balance(primaryTotal)
					.currency(primaryCurrency)
					.coverageStatus(comb.getOverallCoverage())
					.netChange(netChange)
					.build());
		}

		BigDecimal startBal = !points.isEmpty() ? points.get(0).getBalance() : BigDecimal.ZERO;
		BigDecimal endBal = !points.isEmpty() ? points.get(points.size() - 1).getBalance() : BigDecimal.ZERO;
		BigDecimal totalNetChange = endBal.subtract(startBal);
		BigDecimal pctChange = BigDecimal.ZERO;
		if (startBal.compareTo(BigDecimal.ZERO) != 0) {
			pctChange = totalNetChange.divide(startBal.abs(), 4, RoundingMode.HALF_UP).multiply(BigDecimal.valueOf(100));
		}

		return HistoricalBalanceSeriesResponseDTO.builder()
				.pocketId(null)
				.pocketName("Combined Cash Position")
				.currency(primaryCurrency)
				.from(from)
				.to(to)
				.interval(normalizedInterval)
				.startingBalance(startBal)
				.endingBalance(endBal)
				.netChange(totalNetChange)
				.percentageChange(pctChange)
				.overallCoverage(overallCoverage)
				.reconstructionPending(reconstructionPending)
				.series(points)
				.build();
	}

	@Override
	public BalanceComparisonDTO compareBalances(Long userId, Long pocketId, LocalDate from, LocalDate to) {
		Pocket pocket = validatePocketOwned(userId, pocketId);
		if (from == null || to == null) {
			throw new BusinessException("DATE_REQUIRED", "Both 'from' and 'to' dates are required");
		}
		if (from.isAfter(to)) {
			throw new BusinessException("INVALID_DATE_RANGE", "'from' date cannot be after 'to' date");
		}

		HistoricalBalanceDTO fromDto = getHistoricalBalance(userId, pocketId, from);
		HistoricalBalanceDTO toDto = getHistoricalBalance(userId, pocketId, to);

		BigDecimal fromBal = fromDto.getBalance() != null ? fromDto.getBalance() : BigDecimal.ZERO;
		BigDecimal toBal = toDto.getBalance() != null ? toDto.getBalance() : BigDecimal.ZERO;
		BigDecimal absChange = toBal.subtract(fromBal);
		BigDecimal pctChange = BigDecimal.ZERO;

		if (fromBal.compareTo(BigDecimal.ZERO) != 0) {
			pctChange = absChange.divide(fromBal.abs(), 4, RoundingMode.HALF_UP).multiply(BigDecimal.valueOf(100));
		}

		HistoricalCoverageStatus status = fromDto.getCoverageStatus();
		if (toDto.getCoverageStatus() == HistoricalCoverageStatus.UNAVAILABLE) {
			status = HistoricalCoverageStatus.UNAVAILABLE;
		} else if (toDto.getCoverageStatus() == HistoricalCoverageStatus.RECONSTRUCTED_PARTIAL
				&& status != HistoricalCoverageStatus.UNAVAILABLE) {
			status = HistoricalCoverageStatus.RECONSTRUCTED_PARTIAL;
		}

		return BalanceComparisonDTO.builder()
				.pocketId(pocketId)
				.pocketName(pocket.getName())
				.currency(pocket.getCurrency() != null ? pocket.getCurrency() : "IDR")
				.fromDate(from)
				.toDate(to)
				.fromBalance(fromBal)
				.toBalance(toBal)
				.absoluteChange(absChange)
				.percentageChange(pctChange)
				.coverageStatus(status)
				.build();
	}

	@Override
	public BigDecimal calculateTransactionEffect(Pocket pocket, Transaction tx) {
		if (tx == null || tx.getAmount() == null) {
			return BigDecimal.ZERO;
		}
		if (tx.getStatus() != null && !tx.getStatus().equalsIgnoreCase("completed")) {
			return BigDecimal.ZERO;
		}

		boolean isLiability = pocket.getType() != null && pocket.getType().equalsIgnoreCase("liability");
		String type = tx.getType() != null ? tx.getType().toLowerCase() : "";

		return switch (type) {
			case "income" -> isLiability ? tx.getAmount().negate() : tx.getAmount();
			case "expense", "transfer" -> isLiability ? tx.getAmount() : tx.getAmount().negate();
			default -> BigDecimal.ZERO;
		};
	}

	@Override
	public BigDecimal calculateTransferEffect(Pocket pocket, Transfer transfer) {
		if (transfer == null || transfer.getAmount() == null) {
			return BigDecimal.ZERO;
		}

		boolean isLiability = pocket.getType() != null && pocket.getType().equalsIgnoreCase("liability");
		if (pocket.getId().equals(transfer.getFromPocketId())) {
			return isLiability ? transfer.getAmount() : transfer.getAmount().negate();
		} else if (pocket.getId().equals(transfer.getToPocketId())) {
			return isLiability ? transfer.getAmount().negate() : transfer.getAmount();
		}
		return BigDecimal.ZERO;
	}

	private BigDecimal calculateNetTransactions(Pocket pocket, LocalDateTime startTime, LocalDateTime endTime) {
		LambdaQueryWrapper<Transaction> wrapper = new LambdaQueryWrapper<>();
		wrapper.eq(Transaction::getPocketId, pocket.getId())
				.eq(Transaction::getStatus, "completed");

		if (startTime != null) {
			wrapper.gt(Transaction::getTransactionTime, startTime);
		}
		if (endTime != null) {
			wrapper.le(Transaction::getTransactionTime, endTime);
		}

		List<Transaction> transactions = transactionMapper.selectList(wrapper);
		BigDecimal total = BigDecimal.ZERO;
		for (Transaction tx : transactions) {
			total = total.add(calculateTransactionEffect(pocket, tx));
		}
		return total;
	}

	private BigDecimal calculateNetTransfers(Pocket pocket, LocalDateTime startTime, LocalDateTime endTime) {
		LambdaQueryWrapper<Transfer> wrapper = new LambdaQueryWrapper<>();
		wrapper.and(w -> w.eq(Transfer::getFromPocketId, pocket.getId()).or().eq(Transfer::getToPocketId, pocket.getId()));

		if (startTime != null) {
			wrapper.gt(Transfer::getCreateTime, startTime);
		}
		if (endTime != null) {
			wrapper.le(Transfer::getCreateTime, endTime);
		}

		List<Transfer> transfers = transferMapper.selectList(wrapper);
		BigDecimal total = BigDecimal.ZERO;
		for (Transfer transfer : transfers) {
			total = total.add(calculateTransferEffect(pocket, transfer));
		}
		return total;
	}

	private LocalDate findEarliestRecordedDate(Pocket pocket, Optional<PocketOpeningBalance> openingOpt) {
		if (openingOpt.isPresent()) {
			return openingOpt.get().getEffectiveDate();
		}

		// Check earliest transaction
		LambdaQueryWrapper<Transaction> txWrapper = new LambdaQueryWrapper<>();
		txWrapper.eq(Transaction::getPocketId, pocket.getId())
				.orderByAsc(Transaction::getTransactionTime)
				.last("LIMIT 1");
		Transaction earliestTx = transactionMapper.selectOne(txWrapper);
		if (earliestTx != null && earliestTx.getTransactionTime() != null) {
			return earliestTx.getTransactionTime().toLocalDate();
		}

		// Fallback to pocket create time
		if (pocket.getCreateTime() != null) {
			return pocket.getCreateTime().toLocalDate();
		}
		return null;
	}

	private List<LocalDate> generateSeriesDates(LocalDate from, LocalDate to, String interval) {
		List<LocalDate> dates = new ArrayList<>();
		if ("month".equalsIgnoreCase(interval)) {
			YearMonth currentYm = YearMonth.from(from);
			YearMonth endYm = YearMonth.from(to);
			while (!currentYm.isAfter(endYm)) {
				LocalDate endOfMonth = currentYm.atEndOfMonth();
				if (!endOfMonth.isBefore(from) && !endOfMonth.isAfter(to)) {
					dates.add(endOfMonth);
				}
				currentYm = currentYm.plusMonths(1);
			}
			if (!dates.contains(to)) {
				dates.add(to);
			}
		} else {
			LocalDate curr = from;
			while (!curr.isAfter(to)) {
				dates.add(curr);
				curr = curr.plusDays(1);
			}
		}
		return dates;
	}

	private Pocket validatePocketOwned(Long userId, Long pocketId) {
		if (pocketId == null) {
			throw new BusinessException("POCKET_REQUIRED", "Pocket ID is required");
		}
		Pocket pocket = pocketService.getById(pocketId);
		if (pocket == null || !pocket.getUserId().equals(userId)) {
			throw new BusinessException("POCKET_NOT_FOUND", "Pocket not found or not owned: " + pocketId);
		}
		return pocket;
	}
}
