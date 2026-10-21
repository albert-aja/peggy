package com.peggy.business.email;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.business.budget.entity.Budget;
import com.peggy.business.budget.mapper.BudgetMapper;
import com.peggy.business.email.dto.CategorySpendDTO;
import com.peggy.business.email.dto.MonthlyDigestDTO;
import com.peggy.business.email.dto.UserEmailPreferenceDTO;
import com.peggy.business.email.service.EmailDigestTemplateBuilder;
import com.peggy.business.email.service.UserEmailPreferenceService;
import com.peggy.business.email.service.impl.MonthlyDigestCalculationServiceImpl;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transaction.mapper.TransactionMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.Spy;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.time.YearMonth;
import java.util.ArrayList;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class MonthlyDigestCalculationServiceTest {

	@Mock
	private TransactionMapper transactionMapper;

	@Mock
	private BudgetMapper budgetMapper;

	@Mock
	private UserEmailPreferenceService preferenceService;

	@Spy
	private EmailDigestTemplateBuilder templateBuilder = new EmailDigestTemplateBuilder();

	@InjectMocks
	private MonthlyDigestCalculationServiceImpl calculationService;

	private final Long testUserId = 42L;
	private final YearMonth testMonth = YearMonth.of(2026, 9);

	@BeforeEach
	void setUp() {
		UserEmailPreferenceDTO pref = UserEmailPreferenceDTO.builder()
				.userId(testUserId)
				.email("albert@peggy.app")
				.monthlyDigestEnabled(true)
				.preferredCurrency("IDR")
				.build();
		when(preferenceService.getPreferenceByUserId(testUserId)).thenReturn(pref);
	}

	@Test
	void testCalculateMonthlyDigestWithTransactions() {
		List<Transaction> txList = new ArrayList<>();

		// Income: Rp 10,000,000
		Transaction inc = new Transaction();
		inc.setUserId(testUserId);
		inc.setType("INCOME");
		inc.setAmount(new BigDecimal("10000000"));
		inc.setTransactionTime(LocalDateTime.of(2026, 9, 25, 9, 0));
		txList.add(inc);

		// Expense 1: Food & Dining Rp 2,000,000
		Transaction exp1 = new Transaction();
		exp1.setUserId(testUserId);
		exp1.setType("EXPENSE");
		exp1.setMerchantName("Food & Dining");
		exp1.setAmount(new BigDecimal("2000000"));
		exp1.setTransactionTime(LocalDateTime.of(2026, 9, 10, 12, 30));
		txList.add(exp1);

		// Expense 2: Transportation Rp 1,000,000
		Transaction exp2 = new Transaction();
		exp2.setUserId(testUserId);
		exp2.setType("EXPENSE");
		exp2.setMerchantName("Transportation");
		exp2.setAmount(new BigDecimal("1000000"));
		exp2.setTransactionTime(LocalDateTime.of(2026, 9, 15, 8, 0));
		txList.add(exp2);

		when(transactionMapper.selectList(any())).thenReturn(txList);

		// Budget: Rp 5,000,000
		Budget b = new Budget();
		b.setUserId(testUserId);
		b.setAmount(new BigDecimal("5000000"));
		when(budgetMapper.selectList(any())).thenReturn(List.of(b));

		MonthlyDigestDTO digest = calculationService.calculateMonthlyDigest(testUserId, testMonth);

		assertNotNull(digest);
		assertEquals(testUserId, digest.getUserId());
		assertEquals("albert@peggy.app", digest.getUserEmail());
		assertEquals("September 2026", digest.getPeriodTitle());
		assertEquals(new BigDecimal("10000000"), digest.getTotalIncome());
		assertEquals(new BigDecimal("3000000"), digest.getTotalExpense());
		assertEquals(new BigDecimal("7000000"), digest.getNetSavings());
		assertEquals(new BigDecimal("70.0"), digest.getSavingsRate());

		// Categories
		assertNotNull(digest.getTopCategories());
		assertEquals(2, digest.getTopCategories().size());
		CategorySpendDTO topCat = digest.getTopCategories().get(0);
		assertEquals("Food & Dining", topCat.getCategoryName());
		assertEquals(new BigDecimal("2000000"), topCat.getAmount());
		assertEquals(new BigDecimal("66.7"), topCat.getPercentage());

		// Budgets
		assertEquals(new BigDecimal("5000000"), digest.getTotalBudget());
		assertEquals("HEALTHY", digest.getBudgetStatus());

		// Financial Health
		assertTrue(digest.getFinancialHealthScore() >= 80);
		assertNotNull(digest.getFinancialHealthBadge());
		assertNotNull(digest.getKeyInsightSummary());
		assertFalse(digest.getActionableTips().isEmpty());

		// HTML & Text content
		assertNotNull(digest.getHtmlContent());
		assertTrue(digest.getHtmlContent().contains("September 2026"));
		assertTrue(digest.getHtmlContent().contains("Rp 10,000,000"));
		assertNotNull(digest.getTextContent());
		assertTrue(digest.getTextContent().contains("September 2026"));
	}

	@Test
	void testCalculateMonthlyDigestEmptyMonth() {
		when(transactionMapper.selectList(any())).thenReturn(List.of());
		when(budgetMapper.selectList(any())).thenReturn(List.of());

		MonthlyDigestDTO digest = calculationService.calculateMonthlyDigest(testUserId, testMonth);

		assertNotNull(digest);
		assertEquals(BigDecimal.ZERO, digest.getTotalIncome());
		assertEquals(BigDecimal.ZERO, digest.getTotalExpense());
		assertEquals(BigDecimal.ZERO, digest.getNetSavings());
		assertEquals(BigDecimal.ZERO, digest.getSavingsRate());
		assertTrue(digest.getTopCategories().isEmpty());
		assertNotNull(digest.getHtmlContent());
		assertNotNull(digest.getKeyInsightSummary());
		assertTrue(digest.getKeyInsightSummary().contains("No transactions recorded"));
	}
}
