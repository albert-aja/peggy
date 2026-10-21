package com.peggy.business.email.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.business.budget.entity.Budget;
import com.peggy.business.budget.mapper.BudgetMapper;
import com.peggy.business.email.dto.CategorySpendDTO;
import com.peggy.business.email.dto.MonthlyDigestDTO;
import com.peggy.business.email.dto.UserEmailPreferenceDTO;
import com.peggy.business.email.service.EmailDigestTemplateBuilder;
import com.peggy.business.email.service.MonthlyDigestCalculationService;
import com.peggy.business.email.service.UserEmailPreferenceService;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transaction.mapper.TransactionMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;
import java.time.YearMonth;
import java.time.format.DateTimeFormatter;
import java.util.*;

@Slf4j
@Service
@RequiredArgsConstructor
public class MonthlyDigestCalculationServiceImpl implements MonthlyDigestCalculationService {

	private final TransactionMapper transactionMapper;
	private final BudgetMapper budgetMapper;
	private final UserEmailPreferenceService preferenceService;
	private final EmailDigestTemplateBuilder templateBuilder;

	private static final DateTimeFormatter PERIOD_FORMATTER = DateTimeFormatter.ofPattern("MMMM yyyy", Locale.US);
	private static final DateTimeFormatter DATE_FORMATTER = DateTimeFormatter.ofPattern("MMM dd, yyyy", Locale.US);

	@Override
	public MonthlyDigestDTO calculateMonthlyDigest(Long userId, YearMonth targetMonth) {
		if (targetMonth == null) {
			targetMonth = YearMonth.now().minusMonths(1);
		}

		UserEmailPreferenceDTO pref = preferenceService.getPreferenceByUserId(userId);
		String email = pref.getEmail();
		String currency = pref.getPreferredCurrency() != null ? pref.getPreferredCurrency() : "IDR";
		String periodTitle = targetMonth.format(PERIOD_FORMATTER);

		LocalDateTime startOfMonth = targetMonth.atDay(1).atStartOfDay();
		LocalDateTime endOfMonth = targetMonth.atEndOfMonth().atTime(23, 59, 59);

		// Fetch user transactions in this period
		List<Transaction> transactions = transactionMapper.selectList(
				new LambdaQueryWrapper<Transaction>()
						.eq(Transaction::getUserId, userId)
						.eq(Transaction::getDeleted, 0)
						.ge(Transaction::getTransactionTime, startOfMonth)
						.le(Transaction::getTransactionTime, endOfMonth)
						.orderByDesc(Transaction::getTransactionTime));

		BigDecimal totalIncome = BigDecimal.ZERO;
		BigDecimal totalExpense = BigDecimal.ZERO;
		Transaction highestExpenseTx = null;
		Map<String, BigDecimal> categorySpendMap = new HashMap<>();
		Map<String, Integer> categoryCountMap = new HashMap<>();

		for (Transaction tx : transactions) {
			BigDecimal amt = tx.getAmount() != null ? tx.getAmount().abs() : BigDecimal.ZERO;
			String type = tx.getType() != null ? tx.getType().toUpperCase() : "";

			if ("INCOME".equals(type)) {
				totalIncome = totalIncome.add(amt);
			} else if ("EXPENSE".equals(type)) {
				totalExpense = totalExpense.add(amt);

				if (highestExpenseTx == null || amt.compareTo(highestExpenseTx.getAmount()) > 0) {
					highestExpenseTx = tx;
				}

				String categoryKey = resolveCategoryLabel(tx);
				categorySpendMap.put(categoryKey, categorySpendMap.getOrDefault(categoryKey, BigDecimal.ZERO).add(amt));
				categoryCountMap.put(categoryKey, categoryCountMap.getOrDefault(categoryKey, 0) + 1);
			}
		}

		BigDecimal netSavings = totalIncome.subtract(totalExpense);
		BigDecimal savingsRate = BigDecimal.ZERO;
		if (totalIncome.compareTo(BigDecimal.ZERO) > 0) {
			savingsRate = netSavings.divide(totalIncome, 4, RoundingMode.HALF_UP)
					.multiply(BigDecimal.valueOf(100))
					.setScale(1, RoundingMode.HALF_UP);
		}

		// Top Categories calculation
		List<CategorySpendDTO> topCategories = new ArrayList<>();
		if (totalExpense.compareTo(BigDecimal.ZERO) > 0) {
			for (Map.Entry<String, BigDecimal> entry : categorySpendMap.entrySet()) {
				BigDecimal catAmt = entry.getValue();
				BigDecimal pct = catAmt.divide(totalExpense, 4, RoundingMode.HALF_UP)
						.multiply(BigDecimal.valueOf(100))
						.setScale(1, RoundingMode.HALF_UP);

				topCategories.add(CategorySpendDTO.builder()
						.categoryName(entry.getKey())
						.amount(catAmt)
						.percentage(pct)
						.transactionCount(categoryCountMap.getOrDefault(entry.getKey(), 1))
						.build());
			}
			topCategories.sort((a, b) -> b.getAmount().compareTo(a.getAmount()));
			if (topCategories.size() > 4) {
				topCategories = topCategories.subList(0, 4);
			}
		}

		// Budget calculations
		List<Budget> budgets = budgetMapper.selectList(
				new LambdaQueryWrapper<Budget>()
						.eq(Budget::getUserId, userId)
						.eq(Budget::getDeleted, 0));

		BigDecimal totalBudget = BigDecimal.ZERO;
		for (Budget b : budgets) {
			if (b.getAmount() != null) {
				totalBudget = totalBudget.add(b.getAmount());
			}
		}

		BigDecimal budgetAdherencePct = BigDecimal.ZERO;
		String budgetStatus = "NOT_CONFIGURED";
		if (totalBudget.compareTo(BigDecimal.ZERO) > 0) {
			budgetAdherencePct = totalExpense.divide(totalBudget, 4, RoundingMode.HALF_UP)
					.multiply(BigDecimal.valueOf(100))
					.setScale(1, RoundingMode.HALF_UP);
			if (budgetAdherencePct.compareTo(BigDecimal.valueOf(80)) < 0) {
				budgetStatus = "HEALTHY";
			} else if (budgetAdherencePct.compareTo(BigDecimal.valueOf(100)) <= 0) {
				budgetStatus = "WARNING";
			} else {
				budgetStatus = "OVER_BUDGET";
			}
		}

		// Financial Health Score calculation (0 - 100)
		int healthScore = 55;
		if (savingsRate.compareTo(BigDecimal.valueOf(30)) >= 0) {
			healthScore += 30;
		} else if (savingsRate.compareTo(BigDecimal.valueOf(20)) >= 0) {
			healthScore += 20;
		} else if (savingsRate.compareTo(BigDecimal.valueOf(10)) >= 0) {
			healthScore += 10;
		} else if (savingsRate.compareTo(BigDecimal.ZERO) < 0) {
			healthScore -= 20;
		}

		if ("HEALTHY".equals(budgetStatus)) {
			healthScore += 15;
		} else if ("OVER_BUDGET".equals(budgetStatus)) {
			healthScore -= 15;
		}

		if (totalIncome.compareTo(BigDecimal.ZERO) > 0) {
			healthScore += 10;
		}

		healthScore = Math.min(100, Math.max(10, healthScore));

		String healthBadge;
		if (healthScore >= 85) {
			healthBadge = "Super Saver";
		} else if (healthScore >= 70) {
			healthBadge = "Financially Resilient";
		} else if (healthScore >= 50) {
			healthBadge = "Balanced";
		} else {
			healthBadge = "Attention Needed";
		}

		// Smart Insights & Recommendations
		String insightSummary = generateInsightSummary(periodTitle, totalIncome, totalExpense, netSavings, savingsRate, topCategories, currency);
		List<String> tips = generateTips(savingsRate, budgetStatus, topCategories);

		String highestMerchant = highestExpenseTx != null && highestExpenseTx.getMerchantName() != null ? highestExpenseTx.getMerchantName() : "N/A";
		BigDecimal highestAmount = highestExpenseTx != null && highestExpenseTx.getAmount() != null ? highestExpenseTx.getAmount().abs() : BigDecimal.ZERO;
		String highestDate = highestExpenseTx != null && highestExpenseTx.getTransactionTime() != null ? highestExpenseTx.getTransactionTime().format(DATE_FORMATTER) : "N/A";

		MonthlyDigestDTO dto = MonthlyDigestDTO.builder()
				.userId(userId)
				.userEmail(email)
				.displayName("User " + userId)
				.yearMonth(targetMonth.toString())
				.periodTitle(periodTitle)
				.currency(currency)
				.totalIncome(totalIncome)
				.totalExpense(totalExpense)
				.netSavings(netSavings)
				.savingsRate(savingsRate)
				.topCategories(topCategories)
				.totalBudget(totalBudget)
				.budgetSpent(totalExpense)
				.budgetRemaining(totalBudget.subtract(totalExpense).max(BigDecimal.ZERO))
				.budgetAdherencePct(budgetAdherencePct)
				.budgetStatus(budgetStatus)
				.highestExpenseMerchant(highestMerchant)
				.highestExpenseAmount(highestAmount)
				.highestExpenseDate(highestDate)
				.totalTransactions(transactions.size())
				.financialHealthScore(healthScore)
				.financialHealthBadge(healthBadge)
				.keyInsightSummary(insightSummary)
				.actionableTips(tips)
				.generatedAt(LocalDateTime.now())
				.build();

		dto.setHtmlContent(templateBuilder.buildHtml(dto));
		dto.setTextContent(templateBuilder.buildText(dto));

		return dto;
	}

	private String resolveCategoryLabel(Transaction tx) {
		if (tx.getMerchantName() != null && !tx.getMerchantName().isBlank()) {
			return tx.getMerchantName().trim();
		}
		if (tx.getCategoryId() != null) {
			return "Category #" + tx.getCategoryId();
		}
		return "General Expense";
	}

	private String generateInsightSummary(String period, BigDecimal income, BigDecimal expense, BigDecimal net, BigDecimal rate, List<CategorySpendDTO> topCats, String currency) {
		if (expense.compareTo(BigDecimal.ZERO) == 0 && income.compareTo(BigDecimal.ZERO) == 0) {
			return "No transactions recorded for " + period + ". Connect your accounts or log cash expenses to unlock personalized analytics!";
		}
		if (rate.compareTo(BigDecimal.valueOf(25)) >= 0) {
			String topCatName = !topCats.isEmpty() ? topCats.get(0).getCategoryName() : "essential expenses";
			return "Phenomenal discipline! In " + period + ", you retained " + rate + "% of your earnings into net wealth. Your highest expenditure was directed toward " + topCatName + ".";
		}
		if (rate.compareTo(BigDecimal.ZERO) >= 0) {
			return "Solid month! You achieved positive net cashflow in " + period + " with " + rate + "% retained. Maintaining this trajectory protects your liquid emergency buffer.";
		}
		return "Outflow exceeded earnings in " + period + " by " + EmailDigestTemplateBuilder.formatMoney(net.abs(), currency) + ". Consider reviewing your top categories to re-align your burn rate.";
	}

	private List<String> generateTips(BigDecimal savingsRate, String budgetStatus, List<CategorySpendDTO> topCats) {
		List<String> tips = new ArrayList<>();
		if (savingsRate.compareTo(BigDecimal.valueOf(20)) < 0) {
			tips.add("Apply the 50/30/20 rule: allocate 20% of next month's incoming transfers directly into a Goal Pocket before discretionary spending.");
		} else {
			tips.add("Consider sweeping your surplus into an interest-bearing pocket or investment account to compound your gains.");
		}

		if (!topCats.isEmpty()) {
			tips.add("Your primary expense category was '" + topCats.get(0).getCategoryName() + "'. Setting a dedicated budget envelope can shave 10-15% next month.");
		}

		if ("OVER_BUDGET".equals(budgetStatus)) {
			tips.add("Review active category limits in Peggy App > Budgets to prevent repeated month-end shortfalls.");
		} else {
			tips.add("Enable Peggy Tanggal Merah & Holiday Alerts in your Calendar to prepare for upcoming long weekend surges.");
		}
		return tips;
	}
}
