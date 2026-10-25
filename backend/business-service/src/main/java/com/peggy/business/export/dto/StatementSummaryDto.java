package com.peggy.business.export.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.Map;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class StatementSummaryDto {
    private Long userId;
    private String statementId;
    private String period;
    private LocalDateTime generatedAt;
    private BigDecimal openingBalance;
    private BigDecimal totalIncome;
    private BigDecimal totalExpense;
    private BigDecimal netSavings;
    private BigDecimal savingsRate;
    private BigDecimal closingBalance;
    private int transactionCount;
    private int incomeCount;
    private int expenseCount;
    private String primaryCurrency;
    private Map<String, BigDecimal> categoryBreakdown;
    private Map<String, BigDecimal> pocketBreakdown;
}
