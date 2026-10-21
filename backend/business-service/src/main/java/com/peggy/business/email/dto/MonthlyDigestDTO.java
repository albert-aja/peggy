package com.peggy.business.email.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

/**
 * Data representation of a monthly financial insight digest for a user.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class MonthlyDigestDTO {

	private Long userId;
	private String userEmail;
	private String displayName;
	private String yearMonth;
	private String periodTitle;
	private String currency;

	private BigDecimal totalIncome;
	private BigDecimal totalExpense;
	private BigDecimal netSavings;
	private BigDecimal savingsRate;

	private List<CategorySpendDTO> topCategories;

	private BigDecimal totalBudget;
	private BigDecimal budgetSpent;
	private BigDecimal budgetRemaining;
	private BigDecimal budgetAdherencePct;
	private String budgetStatus;

	private String highestExpenseMerchant;
	private BigDecimal highestExpenseAmount;
	private String highestExpenseDate;
	private Integer totalTransactions;

	private Integer financialHealthScore;
	private String financialHealthBadge;
	private String keyInsightSummary;
	private List<String> actionableTips;

	private String htmlContent;
	private String textContent;
	private LocalDateTime generatedAt;
}
