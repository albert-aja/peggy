package com.peggy.business.dataquality;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.business.dataquality.checker.BalanceReconciliationChecker;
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

import com.baomidou.mybatisplus.core.MybatisConfiguration;
import com.baomidou.mybatisplus.core.metadata.TableInfoHelper;
import org.apache.ibatis.builder.MapperBuilderAssistant;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class BalanceReconciliationCheckerTest {

	@Mock
	private PocketMapper pocketMapper;

	@Mock
	private PocketOpeningBalanceService openingBalanceService;

	@Mock
	private HistoricalBalanceService historicalBalanceService;

	@Mock
	private TransactionMapper transactionMapper;

	@Mock
	private TransferMapper transferMapper;

	private BalanceReconciliationChecker checker;
	private final ObjectMapper objectMapper = new ObjectMapper();

	private final Long userId = 1L;
	private final Long pocketId = 10L;
	private Pocket pocket;

	@BeforeEach
	void setUp() {
		MapperBuilderAssistant assistant = new MapperBuilderAssistant(new MybatisConfiguration(), "");
		TableInfoHelper.initTableInfo(assistant, Pocket.class);
		TableInfoHelper.initTableInfo(assistant, Transaction.class);
		TableInfoHelper.initTableInfo(assistant, Transfer.class);
		TableInfoHelper.initTableInfo(assistant, PocketOpeningBalance.class);

		checker = new BalanceReconciliationChecker(
				pocketMapper,
				openingBalanceService,
				historicalBalanceService,
				transactionMapper,
				transferMapper,
				objectMapper);

		pocket = new Pocket();
		pocket.setId(pocketId);
		pocket.setUserId(userId);
		pocket.setName("Main Savings");
		pocket.setType("asset");
		pocket.setCurrency("IDR");
		pocket.setBalance(BigDecimal.valueOf(1000000)); // Stored balance = 1,000,000

		when(pocketMapper.selectList(any())).thenReturn(List.of(pocket));
	}

	@Test
	@DisplayName("Balanced pocket matching independent reconstruction generates zero findings")
	void testBalancedPocket() {
		// Opening balance: 500,000
		PocketOpeningBalance opening = new PocketOpeningBalance();
		opening.setPocketId(pocketId);
		opening.setAmount(BigDecimal.valueOf(500000));
		opening.setEffectiveDate(LocalDate.now().minusDays(10));
		when(openingBalanceService.findValidOpeningBalance(eq(pocketId), any(LocalDate.class)))
				.thenReturn(Optional.of(opening));

		// Transaction effect: +500,000
		Transaction tx = new Transaction();
		tx.setId(1L);
		tx.setAmount(BigDecimal.valueOf(500000));
		tx.setType("income");
		tx.setStatus("completed");
		when(transactionMapper.selectList(any())).thenReturn(List.of(tx));
		when(historicalBalanceService.calculateTransactionEffect(eq(pocket), eq(tx)))
				.thenReturn(BigDecimal.valueOf(500000));

		// Net transfers: 0
		when(transferMapper.selectList(any())).thenReturn(Collections.emptyList());

		List<DataQualityFindingDTO> findings = checker.runCheck("USER", null, userId);
		assertTrue(findings.isEmpty(), "Reconciled pocket should produce no findings");
		// Ensure stored balance was never mutated
		assertEquals(BigDecimal.valueOf(1000000), pocket.getBalance());
	}

	@Test
	@DisplayName("Discrepancy between stored balance and reconstructed balance produces BALANCE_DISCREPANCY finding")
	void testDiscrepancyDetection() {
		// Stored balance = 1,000,000
		// But opening balance = 500,000 and net tx = +200,000 -> Expected = 700,000. Discrepancy = 300,000.
		PocketOpeningBalance opening = new PocketOpeningBalance();
		opening.setPocketId(pocketId);
		opening.setAmount(BigDecimal.valueOf(500000));
		opening.setEffectiveDate(LocalDate.now().minusDays(5));
		when(openingBalanceService.findValidOpeningBalance(eq(pocketId), any(LocalDate.class)))
				.thenReturn(Optional.of(opening));

		Transaction tx = new Transaction();
		tx.setId(2L);
		tx.setAmount(BigDecimal.valueOf(200000));
		when(transactionMapper.selectList(any())).thenReturn(List.of(tx));
		when(historicalBalanceService.calculateTransactionEffect(eq(pocket), eq(tx)))
				.thenReturn(BigDecimal.valueOf(200000));
		when(transferMapper.selectList(any())).thenReturn(Collections.emptyList());

		List<DataQualityFindingDTO> findings = checker.runCheck("USER", null, userId);
		assertEquals(1, findings.size());
		DataQualityFindingDTO finding = findings.get(0);

		assertEquals("BALANCE_DISCREPANCY", finding.getIssueCode());
		assertEquals("HIGH", finding.getSeverity());
		assertEquals(String.valueOf(pocketId), finding.getResourceId());
		assertTrue(finding.getDescription().contains("Stored balance is IDR 1000000.00"));
		assertTrue(finding.getDescription().contains("reconstructed balance is IDR 700000.00"));
		assertTrue(finding.getDetails().contains("300000"));

		// Balance must NOT be mutated!
		assertEquals(BigDecimal.valueOf(1000000), pocket.getBalance());
	}
}
