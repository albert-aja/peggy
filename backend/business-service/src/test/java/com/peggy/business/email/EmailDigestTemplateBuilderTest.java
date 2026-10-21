package com.peggy.business.email;

import com.peggy.business.email.dto.CategorySpendDTO;
import com.peggy.business.email.dto.MonthlyDigestDTO;
import com.peggy.business.email.service.EmailDigestTemplateBuilder;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

class EmailDigestTemplateBuilderTest {

	private EmailDigestTemplateBuilder templateBuilder;

	@BeforeEach
	void setUp() {
		templateBuilder = new EmailDigestTemplateBuilder();
	}

	@Test
	void testBuildHtmlIncludesKeyMetricsAndBrand() {
		MonthlyDigestDTO dto = MonthlyDigestDTO.builder()
				.userId(101L)
				.userEmail("jane@peggy.app")
				.displayName("Jane Doe")
				.periodTitle("October 2026")
				.currency("IDR")
				.totalIncome(new BigDecimal("15000000"))
				.totalExpense(new BigDecimal("5000000"))
				.netSavings(new BigDecimal("10000000"))
				.savingsRate(new BigDecimal("66.7"))
				.financialHealthScore(88)
				.financialHealthBadge("Super Saver")
				.topCategories(List.of(
						CategorySpendDTO.builder()
								.categoryName("Groceries")
								.amount(new BigDecimal("2500000"))
								.percentage(new BigDecimal("50.0"))
								.transactionCount(5)
								.build()
				))
				.keyInsightSummary("Phenomenal financial discipline!")
				.actionableTips(List.of("Keep your 50/30/20 target", "Automate savings"))
				.build();

		String html = templateBuilder.buildHtml(dto);

		assertNotNull(html);
		assertTrue(html.contains("Jane Doe"));
		assertTrue(html.contains("October 2026"));
		assertTrue(html.contains("Rp 15,000,000"));
		assertTrue(html.contains("Rp 5,000,000"));
		assertTrue(html.contains("Rp 10,000,000"));
		assertTrue(html.contains("66.7%"));
		assertTrue(html.contains("88"));
		assertTrue(html.contains("Super Saver"));
		assertTrue(html.contains("Groceries"));
		assertTrue(html.contains("Peggy"));
		assertTrue(html.contains("Settings &gt; Email Notifications"));
	}

	@Test
	void testBuildTextIncludesCleanSummary() {
		MonthlyDigestDTO dto = MonthlyDigestDTO.builder()
				.userId(101L)
				.userEmail("jane@peggy.app")
				.displayName("Jane Doe")
				.periodTitle("October 2026")
				.currency("USD")
				.totalIncome(new BigDecimal("3000.00"))
				.totalExpense(new BigDecimal("1200.00"))
				.netSavings(new BigDecimal("1800.00"))
				.savingsRate(new BigDecimal("60.0"))
				.financialHealthScore(85)
				.financialHealthBadge("Super Saver")
				.keyInsightSummary("Great job saving money.")
				.build();

		String text = templateBuilder.buildText(dto);

		assertNotNull(text);
		assertTrue(text.contains("PEGGY MONTHLY FINANCIAL DIGEST - October 2026"));
		assertTrue(text.contains("Jane Doe"));
		assertTrue(text.contains("USD 3,000.00"));
		assertTrue(text.contains("USD 1,200.00"));
		assertTrue(text.contains("USD 1,800.00"));
		assertTrue(text.contains("60.0%"));
	}

	@Test
	void testFormatMoneyDifferentCurrencies() {
		assertEquals("Rp 1,500,000", EmailDigestTemplateBuilder.formatMoney(new BigDecimal("1500000"), "IDR"));
		assertEquals("USD 250.50", EmailDigestTemplateBuilder.formatMoney(new BigDecimal("250.5"), "USD"));
		assertEquals("EUR 1,200.00", EmailDigestTemplateBuilder.formatMoney(new BigDecimal("1200"), "EUR"));
	}
}
