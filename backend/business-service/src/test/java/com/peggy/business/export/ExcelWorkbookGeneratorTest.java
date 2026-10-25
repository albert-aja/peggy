package com.peggy.business.export;

import com.peggy.business.export.dto.StatementSummaryDto;
import com.peggy.business.export.service.ExcelWorkbookGenerator;
import com.peggy.business.transaction.entity.Transaction;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.*;
import java.util.zip.ZipEntry;
import java.util.zip.ZipInputStream;

import static org.junit.jupiter.api.Assertions.*;

class ExcelWorkbookGeneratorTest {

    private ExcelWorkbookGenerator generator;

    @BeforeEach
    void setUp() {
        generator = new ExcelWorkbookGenerator();
    }

    @Test
    void generateWorkbook_producesValidOpenXmlMultiSheetArchive() throws IOException {
        StatementSummaryDto summary = StatementSummaryDto.builder()
                .userId(1L)
                .statementId("STMT-1-2026-10")
                .period("OCTOBER 2026")
                .primaryCurrency("IDR")
                .openingBalance(new BigDecimal("1000000.00"))
                .totalIncome(new BigDecimal("5000000.00"))
                .totalExpense(new BigDecimal("2000000.00"))
                .netSavings(new BigDecimal("3000000.00"))
                .savingsRate(new BigDecimal("60.00"))
                .closingBalance(new BigDecimal("4000000.00"))
                .transactionCount(1)
                .categoryBreakdown(Map.of("Dining", new BigDecimal("500000.00")))
                .pocketBreakdown(Map.of("GoPay", new BigDecimal("1200000.00")))
                .build();

        Transaction tx = new Transaction();
        tx.setId(201L);
        tx.setMerchantName("Coffee Shop");
        tx.setCategoryId(3L);
        tx.setPocketId(1L);
        tx.setType("EXPENSE");
        tx.setAmount(new BigDecimal("45000.00"));
        tx.setStatus("completed");
        tx.setTransactionTime(LocalDateTime.of(2026, 10, 10, 10, 15));

        byte[] xlsxBytes = generator.generateWorkbook(summary, List.of(tx));

        assertNotNull(xlsxBytes);
        assertTrue(xlsxBytes.length > 500, "XLSX archive must contain substantial bytes");

        // Validate ZIP structure (magic bytes 0x50, 0x4B, 0x03, 0x04)
        assertEquals(0x50, xlsxBytes[0]);
        assertEquals(0x4B, xlsxBytes[1]);

        Set<String> entryNames = new HashSet<>();
        try (ZipInputStream zis = new ZipInputStream(new ByteArrayInputStream(xlsxBytes))) {
            ZipEntry entry;
            while ((entry = zis.getNextEntry()) != null) {
                entryNames.add(entry.getName());
                zis.closeEntry();
            }
        }

        assertTrue(entryNames.contains("[Content_Types].xml"), "Must include [Content_Types].xml");
        assertTrue(entryNames.contains("_rels/.rels"), "Must include _rels/.rels");
        assertTrue(entryNames.contains("xl/workbook.xml"), "Must include xl/workbook.xml");
        assertTrue(entryNames.contains("xl/worksheets/sheet1.xml"), "Must include Sheet 1 Executive Summary");
        assertTrue(entryNames.contains("xl/worksheets/sheet2.xml"), "Must include Sheet 2 Transaction Ledger");
        assertTrue(entryNames.contains("xl/worksheets/sheet3.xml"), "Must include Sheet 3 Category Breakdown");
        assertTrue(entryNames.contains("xl/worksheets/sheet4.xml"), "Must include Sheet 4 Pocket Balances");
        assertTrue(entryNames.contains("xl/styles.xml"), "Must include xl/styles.xml");
    }
}
