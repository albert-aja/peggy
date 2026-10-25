package com.peggy.business.export;

import com.peggy.business.export.dto.StatementSummaryDto;
import com.peggy.business.export.service.PdfStatementGenerator;
import com.peggy.business.transaction.entity.Transaction;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

class PdfStatementGeneratorTest {

    private PdfStatementGenerator generator;

    @BeforeEach
    void setUp() {
        generator = new PdfStatementGenerator();
    }

    @Test
    void generatePdf_producesCompliantPdf14Document() {
        StatementSummaryDto summary = StatementSummaryDto.builder()
                .userId(1L)
                .statementId("STMT-1-2026-10")
                .period("OCTOBER 2026")
                .openingBalance(new BigDecimal("1500000.00"))
                .totalIncome(new BigDecimal("8500000.00"))
                .totalExpense(new BigDecimal("3200000.00"))
                .netSavings(new BigDecimal("5300000.00"))
                .savingsRate(new BigDecimal("62.35"))
                .closingBalance(new BigDecimal("6800000.00"))
                .transactionCount(2)
                .incomeCount(1)
                .expenseCount(1)
                .categoryBreakdown(Map.of("Food & Beverage", new BigDecimal("1200000.00")))
                .pocketBreakdown(Map.of("BCA Pocket", new BigDecimal("5000000.00")))
                .build();

        Transaction tx1 = new Transaction();
        tx1.setId(101L);
        tx1.setMerchantName("Salary Tech Corp");
        tx1.setType("INCOME");
        tx1.setAmount(new BigDecimal("8500000.00"));
        tx1.setTransactionTime(LocalDateTime.of(2026, 10, 1, 9, 0));

        Transaction tx2 = new Transaction();
        tx2.setId(102L);
        tx2.setMerchantName("Supermarket Groceries");
        tx2.setType("EXPENSE");
        tx2.setAmount(new BigDecimal("450000.00"));
        tx2.setTransactionTime(LocalDateTime.of(2026, 10, 5, 14, 30));

        byte[] pdfBytes = generator.generatePdf(summary, List.of(tx1, tx2));

        assertNotNull(pdfBytes);
        assertTrue(pdfBytes.length > 500, "PDF document must contain substantial content");

        String pdfString = new String(pdfBytes, StandardCharsets.ISO_8859_1);
        assertTrue(pdfString.startsWith("%PDF-1.4"), "Must start with %PDF-1.4 header");
        assertTrue(pdfString.contains("PEGGY PERSONAL FINANCE"), "Must contain brand header");
        assertTrue(pdfString.contains("STMT-1-2026-10"), "Must contain statement reference ID");
        assertTrue(pdfString.contains("OCTOBER 2026"), "Must contain period label");
        assertTrue(pdfString.contains("xref"), "Must contain cross-reference table");
        assertTrue(pdfString.contains("trailer"), "Must contain trailer dictionary");
        assertTrue(pdfString.endsWith("%%EOF\n") || pdfString.endsWith("%%EOF"), "Must end with %%EOF marker");
    }
}
