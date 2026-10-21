package com.peggy.business.historicalbalance;

import com.peggy.business.historicalbalance.dto.*;
import com.peggy.business.historicalbalance.entity.PocketBalanceSnapshot;
import com.peggy.business.historicalbalance.entity.PocketOpeningBalance;
import com.peggy.business.historicalbalance.service.BalanceSnapshotService;
import com.peggy.business.historicalbalance.service.PocketOpeningBalanceService;
import com.peggy.business.historicalbalance.service.impl.HistoricalBalanceServiceImpl;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transaction.mapper.TransactionMapper;
import com.peggy.business.transfer.entity.Transfer;
import com.peggy.business.transfer.mapper.TransferMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings;
import org.mockito.quality.Strictness;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.Collections;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class HistoricalBalanceServiceTest {

	@Mock
	private PocketService pocketService;

	@Mock
	private PocketOpeningBalanceService openingBalanceService;

	@Mock
	private BalanceSnapshotService snapshotService;

	@Mock
	private TransactionMapper transactionMapper;

	@Mock
	private TransferMapper transferMapper;

	private HistoricalBalanceServiceImpl historicalBalanceService;

	private final Long userId = 100L;
	private final Long pocketId = 1L;
	private Pocket assetPocket;
	private Pocket liabilityPocket;

	@BeforeEach
	void setUp() {
		historicalBalanceService = new HistoricalBalanceServiceImpl(
				pocketService,
				openingBalanceService,
				snapshotService,
				transactionMapper,
				transferMapper
		);

		assetPocket = new Pocket();
		assetPocket.setId(pocketId);
		assetPocket.setUserId(userId);
		assetPocket.setName("Main Cash Pocket");
		assetPocket.setType("asset");
		assetPocket.setCurrency("IDR");
		assetPocket.setBalance(new BigDecimal("15000000.00"));
		assetPocket.setCreateTime(LocalDateTime.of(2025, 1, 1, 0, 0));

		liabilityPocket = new Pocket();
		liabilityPocket.setId(2L);
		liabilityPocket.setUserId(userId);
		liabilityPocket.setName("Credit Card");
		liabilityPocket.setType("liability");
		liabilityPocket.setCurrency("IDR");
		liabilityPocket.setBalance(new BigDecimal("2000000.00"));
		liabilityPocket.setCreateTime(LocalDateTime.of(2025, 1, 1, 0, 0));

		when(pocketService.getById(pocketId)).thenReturn(assetPocket);
		when(pocketService.getById(2L)).thenReturn(liabilityPocket);
		when(snapshotService.hasPendingReconstruction(anyLong())).thenReturn(false);
	}

	@Test
	@DisplayName("1. Opening balance with no transactions reflects exact opening amount")
	void testOpeningBalanceWithNoTransactions() {
		LocalDate queryDate = LocalDate.of(2025, 1, 15);

		PocketOpeningBalance opening = new PocketOpeningBalance();
		opening.setPocketId(pocketId);
		opening.setUserId(userId);
		opening.setAmount(new BigDecimal("5000000.00"));
		opening.setEffectiveDate(LocalDate.of(2025, 1, 1));
		opening.setCurrency("IDR");

		when(openingBalanceService.findValidOpeningBalance(pocketId, queryDate))
				.thenReturn(Optional.of(opening));
		when(snapshotService.findNearestValidSnapshot(pocketId, queryDate))
				.thenReturn(Optional.empty());
		when(transactionMapper.selectList(any())).thenReturn(Collections.emptyList());
		when(transferMapper.selectList(any())).thenReturn(Collections.emptyList());

		HistoricalBalanceDTO result = historicalBalanceService.getHistoricalBalance(userId, pocketId, queryDate);

		assertEquals(new BigDecimal("5000000.00"), result.getBalance());
		assertEquals(HistoricalCoverageStatus.COMPLETE, result.getCoverageStatus());
		assertFalse(result.isReconstructionPending());
	}

	@Test
	@DisplayName("2. Opening balance plus income increases asset pocket balance")
	void testOpeningBalancePlusIncome() {
		LocalDate queryDate = LocalDate.of(2025, 1, 31);

		PocketOpeningBalance opening = new PocketOpeningBalance();
		opening.setPocketId(pocketId);
		opening.setUserId(userId);
		opening.setAmount(new BigDecimal("5000000.00"));
		opening.setEffectiveDate(LocalDate.of(2025, 1, 1));

		Transaction salaryTx = new Transaction();
		salaryTx.setPocketId(pocketId);
		salaryTx.setAmount(new BigDecimal("10000000.00"));
		salaryTx.setType("income");
		salaryTx.setStatus("completed");
		salaryTx.setTransactionTime(LocalDateTime.of(2025, 1, 25, 10, 0));

		when(openingBalanceService.findValidOpeningBalance(pocketId, queryDate))
				.thenReturn(Optional.of(opening));
		when(snapshotService.findNearestValidSnapshot(pocketId, queryDate))
				.thenReturn(Optional.empty());
		when(transactionMapper.selectList(any())).thenReturn(List.of(salaryTx));
		when(transferMapper.selectList(any())).thenReturn(Collections.emptyList());

		HistoricalBalanceDTO result = historicalBalanceService.getHistoricalBalance(userId, pocketId, queryDate);

		// 5,000,000 + 10,000,000 = 15,000,000
		assertEquals(new BigDecimal("15000000.00"), result.getBalance());
		assertEquals(HistoricalCoverageStatus.COMPLETE, result.getCoverageStatus());
	}

	@Test
	@DisplayName("3. Opening balance plus income and expenses reconstructs correct end-of-month balance")
	void testOpeningBalanceWithIncomeAndExpense() {
		LocalDate queryDate = LocalDate.of(2025, 2, 28);

		PocketOpeningBalance opening = new PocketOpeningBalance();
		opening.setPocketId(pocketId);
		opening.setAmount(new BigDecimal("5000000.00"));
		opening.setEffectiveDate(LocalDate.of(2025, 1, 1));

		Transaction salaryTx = new Transaction();
		salaryTx.setPocketId(pocketId);
		salaryTx.setAmount(new BigDecimal("10000000.00"));
		salaryTx.setType("income");
		salaryTx.setStatus("completed");
		salaryTx.setTransactionTime(LocalDateTime.of(2025, 1, 25, 10, 0));

		Transaction expenseTx = new Transaction();
		expenseTx.setPocketId(pocketId);
		expenseTx.setAmount(new BigDecimal("3000000.00"));
		expenseTx.setType("expense");
		expenseTx.setStatus("completed");
		expenseTx.setTransactionTime(LocalDateTime.of(2025, 2, 10, 15, 0));

		when(openingBalanceService.findValidOpeningBalance(pocketId, queryDate))
				.thenReturn(Optional.of(opening));
		when(snapshotService.findNearestValidSnapshot(pocketId, queryDate))
				.thenReturn(Optional.empty());
		when(transactionMapper.selectList(any())).thenReturn(List.of(salaryTx, expenseTx));
		when(transferMapper.selectList(any())).thenReturn(Collections.emptyList());

		HistoricalBalanceDTO result = historicalBalanceService.getHistoricalBalance(userId, pocketId, queryDate);

		// 5M + 10M - 3M = 12M
		assertEquals(new BigDecimal("12000000.00"), result.getBalance());
	}

	@Test
	@DisplayName("4. Nearest valid non-stale snapshot is used as checkpoint for fast reconstruction")
	void testReplayFromNearestSnapshotCheckpoint() {
		LocalDate queryDate = LocalDate.of(2025, 3, 15);

		// Snapshot at end of February = 12,000,000
		PocketBalanceSnapshot febSnapshot = new PocketBalanceSnapshot();
		febSnapshot.setPocketId(pocketId);
		febSnapshot.setSnapshotDate(LocalDate.of(2025, 2, 28));
		febSnapshot.setBalance(new BigDecimal("12000000.00"));
		febSnapshot.setIsStale(0);

		// Activity in March before query date
		Transaction marchExpense = new Transaction();
		marchExpense.setPocketId(pocketId);
		marchExpense.setAmount(new BigDecimal("1500000.00"));
		marchExpense.setType("expense");
		marchExpense.setStatus("completed");
		marchExpense.setTransactionTime(LocalDateTime.of(2025, 3, 10, 12, 0));

		when(snapshotService.findNearestValidSnapshot(pocketId, queryDate))
				.thenReturn(Optional.of(febSnapshot));
		when(openingBalanceService.findValidOpeningBalance(pocketId, queryDate))
				.thenReturn(Optional.empty());
		when(transactionMapper.selectList(any())).thenReturn(List.of(marchExpense));
		when(transferMapper.selectList(any())).thenReturn(Collections.emptyList());

		HistoricalBalanceDTO result = historicalBalanceService.getHistoricalBalance(userId, pocketId, queryDate);

		// 12M - 1.5M = 10.5M
		assertEquals(new BigDecimal("10500000.00"), result.getBalance());
	}

	@Test
	@DisplayName("5. Transfer between pockets moves balance without creating income or expense")
	void testTransferBetweenTwoPockets() {
		LocalDate queryDate = LocalDate.of(2025, 4, 1);

		Transfer transfer = new Transfer();
		transfer.setId(10L);
		transfer.setUserId(userId);
		transfer.setFromPocketId(pocketId); // assetPocket
		transfer.setToPocketId(2L);       // liabilityPocket
		transfer.setAmount(new BigDecimal("2000000.00"));
		transfer.setCreateTime(LocalDateTime.of(2025, 3, 20, 14, 0));

		BigDecimal sourceEffect = historicalBalanceService.calculateTransferEffect(assetPocket, transfer);
		BigDecimal destEffect = historicalBalanceService.calculateTransferEffect(liabilityPocket, transfer);

		// Source asset pocket decreases
		assertEquals(new BigDecimal("-2000000.00"), sourceEffect);
		// Destination liability pocket debt decreases (repayment!)
		assertEquals(new BigDecimal("-2000000.00"), destEffect);
	}

	@Test
	@DisplayName("6. Credit card expense increases outstanding liability")
	void testCreditCardExpenseIncreasesLiability() {
		Transaction ccPurchase = new Transaction();
		ccPurchase.setPocketId(2L);
		ccPurchase.setAmount(new BigDecimal("750000.00"));
		ccPurchase.setType("expense");
		ccPurchase.setStatus("completed");

		BigDecimal effect = historicalBalanceService.calculateTransactionEffect(liabilityPocket, ccPurchase);

		// In liability pocket, an expense increases outstanding balance
		assertEquals(new BigDecimal("750000.00"), effect);
	}

	@Test
	@DisplayName("7. Missing history returns UNAVAILABLE coverage status")
	void testMissingHistoryReturnsUnavailable() {
		LocalDate pastDate = LocalDate.of(2020, 1, 1);

		when(openingBalanceService.findValidOpeningBalance(pocketId, pastDate))
				.thenReturn(Optional.empty());
		when(transactionMapper.selectOne(any())).thenReturn(null);

		HistoricalBalanceDTO result = historicalBalanceService.getHistoricalBalance(userId, pocketId, pastDate);

		assertEquals(HistoricalCoverageStatus.UNAVAILABLE, result.getCoverageStatus());
		assertEquals(BigDecimal.ZERO, result.getBalance());
	}

	@Test
	@DisplayName("8. Combined historical balance groups by currency and prevents cross-currency summation")
	void testCombinedBalanceMultiCurrencyIsolation() {
		Pocket usdPocket = new Pocket();
		usdPocket.setId(3L);
		usdPocket.setUserId(userId);
		usdPocket.setName("USD Savings");
		usdPocket.setType("asset");
		usdPocket.setCurrency("USD");
		usdPocket.setBalance(new BigDecimal("1000.00"));
		usdPocket.setCreateTime(LocalDateTime.of(2025, 1, 1, 0, 0));

		when(pocketService.listByUserId(userId)).thenReturn(List.of(assetPocket, usdPocket));
		when(pocketService.getById(3L)).thenReturn(usdPocket);

		LocalDate queryDate = LocalDate.of(2025, 5, 1);

		when(openingBalanceService.findValidOpeningBalance(anyLong(), any()))
				.thenReturn(Optional.empty());
		when(snapshotService.findNearestValidSnapshot(anyLong(), any()))
				.thenReturn(Optional.empty());
		when(transactionMapper.selectList(any())).thenReturn(Collections.emptyList());
		when(transferMapper.selectList(any())).thenReturn(Collections.emptyList());

		CombinedHistoricalBalanceDTO combined = historicalBalanceService.getCombinedHistoricalBalance(userId, queryDate);

		assertEquals(2, combined.getTotalPockets());
		assertEquals(2, combined.getBalancesByCurrency().size());

		List<String> currencies = combined.getBalancesByCurrency().stream()
				.map(CurrencyBalanceDTO::getCurrency)
				.toList();
		assertTrue(currencies.contains("IDR"));
		assertTrue(currencies.contains("USD"));
	}

	@Test
	@DisplayName("9. Balance comparison computes absolute and percentage change")
	void testBalanceComparison() {
		LocalDate from = LocalDate.of(2025, 1, 1);
		LocalDate to = LocalDate.of(2025, 1, 31);

		PocketBalanceSnapshot snap1 = new PocketBalanceSnapshot();
		snap1.setPocketId(pocketId);
		snap1.setSnapshotDate(from);
		snap1.setBalance(new BigDecimal("10000000.00"));
		snap1.setIsStale(0);

		PocketBalanceSnapshot snap2 = new PocketBalanceSnapshot();
		snap2.setPocketId(pocketId);
		snap2.setSnapshotDate(to);
		snap2.setBalance(new BigDecimal("12000000.00"));
		snap2.setIsStale(0);

		when(snapshotService.findNearestValidSnapshot(pocketId, from)).thenReturn(Optional.of(snap1));
		when(snapshotService.findNearestValidSnapshot(pocketId, to)).thenReturn(Optional.of(snap2));
		when(transactionMapper.selectList(any())).thenReturn(Collections.emptyList());
		when(transferMapper.selectList(any())).thenReturn(Collections.emptyList());

		BalanceComparisonDTO comparison = historicalBalanceService.compareBalances(userId, pocketId, from, to);

		assertEquals(new BigDecimal("10000000.00"), comparison.getFromBalance());
		assertEquals(new BigDecimal("12000000.00"), comparison.getToBalance());
		assertEquals(new BigDecimal("2000000.00"), comparison.getAbsoluteChange());
		assertEquals(new BigDecimal("20.0000"), comparison.getPercentageChange());
	}
}
