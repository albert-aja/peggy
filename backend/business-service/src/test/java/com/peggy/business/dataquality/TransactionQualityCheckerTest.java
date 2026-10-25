package com.peggy.business.dataquality;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.business.dataquality.checker.TransactionQualityChecker;
import com.peggy.business.dataquality.dto.DataQualityFindingDTO;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.mapper.PocketMapper;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transaction.mapper.TransactionMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings;
import org.mockito.quality.Strictness;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import com.baomidou.mybatisplus.core.MybatisConfiguration;
import com.baomidou.mybatisplus.core.metadata.TableInfoHelper;
import org.apache.ibatis.builder.MapperBuilderAssistant;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class TransactionQualityCheckerTest {

	@Mock
	private TransactionMapper transactionMapper;

	@Mock
	private PocketMapper pocketMapper;

	private TransactionQualityChecker checker;
	private final ObjectMapper objectMapper = new ObjectMapper();

	@BeforeEach
	void setUp() {
		MapperBuilderAssistant assistant = new MapperBuilderAssistant(new MybatisConfiguration(), "");
		TableInfoHelper.initTableInfo(assistant, Transaction.class);
		TableInfoHelper.initTableInfo(assistant, Pocket.class);

		checker = new TransactionQualityChecker(transactionMapper, pocketMapper, objectMapper);

		Pocket p1 = new Pocket();
		p1.setId(10L);
		p1.setName("Cash Pocket");
		when(pocketMapper.selectList(any())).thenReturn(List.of(p1));
	}

	@Test
	@DisplayName("Valid transaction with category and valid amount produces zero findings")
	void testCleanTransaction() {
		Transaction tx = new Transaction();
		tx.setId(100L);
		tx.setUserId(1L);
		tx.setPocketId(10L);
		tx.setAmount(BigDecimal.valueOf(50000));
		tx.setType("expense");
		tx.setStatus("completed");
		tx.setCategoryId(5L);
		tx.setTransactionTime(LocalDateTime.now());

		when(transactionMapper.selectList(any(LambdaQueryWrapper.class))).thenReturn(List.of(tx));

		List<DataQualityFindingDTO> findings = checker.runCheck("USER", null, 1L);
		assertTrue(findings.isEmpty(), "Valid transaction should produce no quality findings");
	}

	@Test
	@DisplayName("Uncategorized expense generates TX_MISSING_CATEGORY finding")
	void testMissingCategory() {
		Transaction tx = new Transaction();
		tx.setId(101L);
		tx.setUserId(1L);
		tx.setPocketId(10L);
		tx.setAmount(BigDecimal.valueOf(75000));
		tx.setType("expense");
		tx.setStatus("completed");
		tx.setCategoryId(null); // Uncategorized
		tx.setTransactionTime(LocalDateTime.now());

		when(transactionMapper.selectList(any(LambdaQueryWrapper.class))).thenReturn(List.of(tx));

		List<DataQualityFindingDTO> findings = checker.runCheck("USER", null, 1L);
		assertEquals(1, findings.size());
		assertEquals("TX_MISSING_CATEGORY", findings.get(0).getIssueCode());
		assertEquals("LOW", findings.get(0).getSeverity());
		assertTrue(findings.get(0).getDeduplicationKey().contains("101"));
	}

	@Test
	@DisplayName("Invalid zero or negative amount generates TX_INVALID_AMOUNT finding")
	void testInvalidAmount() {
		Transaction tx = new Transaction();
		tx.setId(102L);
		tx.setUserId(1L);
		tx.setPocketId(10L);
		tx.setAmount(BigDecimal.ZERO);
		tx.setType("income");
		tx.setStatus("completed");
		tx.setCategoryId(2L);
		tx.setTransactionTime(LocalDateTime.now());

		when(transactionMapper.selectList(any(LambdaQueryWrapper.class))).thenReturn(List.of(tx));

		List<DataQualityFindingDTO> findings = checker.runCheck("USER", null, 1L);
		assertEquals(1, findings.size());
		assertEquals("TX_INVALID_AMOUNT", findings.get(0).getIssueCode());
		assertEquals("HIGH", findings.get(0).getSeverity());
	}

	@Test
	@DisplayName("Duplicate transactions with same pocket, amount, and close timestamp are detected")
	void testDuplicateTransactionDetection() {
		LocalDateTime now = LocalDateTime.now();

		Transaction tx1 = new Transaction();
		tx1.setId(201L);
		tx1.setUserId(1L);
		tx1.setPocketId(10L);
		tx1.setAmount(BigDecimal.valueOf(120000));
		tx1.setType("expense");
		tx1.setStatus("completed");
		tx1.setCategoryId(3L);
		tx1.setMerchantName("Starbucks");
		tx1.setTransactionTime(now.minusMinutes(5));

		Transaction tx2 = new Transaction();
		tx2.setId(202L);
		tx2.setUserId(1L);
		tx2.setPocketId(10L);
		tx2.setAmount(BigDecimal.valueOf(120000));
		tx2.setType("expense");
		tx2.setStatus("completed");
		tx2.setCategoryId(3L);
		tx2.setMerchantName("Starbucks");
		tx2.setTransactionTime(now);

		when(transactionMapper.selectList(any(LambdaQueryWrapper.class))).thenReturn(List.of(tx1, tx2));

		List<DataQualityFindingDTO> findings = checker.runCheck("USER", null, 1L);
		assertEquals(1, findings.size());
		assertEquals("TX_POSSIBLE_DUPLICATE", findings.get(0).getIssueCode());
		assertEquals("MEDIUM", findings.get(0).getSeverity());
		assertTrue(findings.get(0).getDescription().contains("duplicate"));
	}
}
