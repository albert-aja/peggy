package com.peggy.business.export;

import com.peggy.business.export.dto.MasterDataExportDto;
import com.peggy.business.export.dto.StatementExportRequest;
import com.peggy.business.export.dto.StatementSummaryDto;
import com.peggy.business.export.service.ExcelWorkbookGenerator;
import com.peggy.business.export.service.ExportService;
import com.peggy.business.export.service.PdfStatementGenerator;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transaction.service.TransactionService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class ExportServiceTest {

    @Mock
    private TransactionService transactionService;

    @Mock
    private PocketService pocketService;

    private PdfStatementGenerator pdfGenerator;
    private ExcelWorkbookGenerator excelGenerator;
    private ExportService exportService;

    @BeforeEach
    void setUp() {
        pdfGenerator = new PdfStatementGenerator();
        excelGenerator = new ExcelWorkbookGenerator();
        exportService = new ExportService(transactionService, pocketService, pdfGenerator, excelGenerator);
    }

    @Test
    void getStatementSummary_calculatesCorrectTotalsAndMetrics() {
        Long userId = 1L;
        Transaction tx1 = new Transaction();
        tx1.setId(1L);
        tx1.setType("INCOME");
        tx1.setAmount(new BigDecimal("10000000.00"));
        tx1.setTransactionTime(LocalDateTime.of(2026, 10, 1, 10, 0));

        Transaction tx2 = new Transaction();
        tx2.setId(2L);
        tx2.setType("EXPENSE");
        tx2.setAmount(new BigDecimal("3000000.00"));
        tx2.setCategoryId(10L);
        tx2.setPocketId(5L);
        tx2.setTransactionTime(LocalDateTime.of(2026, 10, 5, 12, 0));

        Pocket pocket = new Pocket();
        pocket.setId(5L);
        pocket.setBalance(new BigDecimal("12000000.00"));

        when(transactionService.listByUserId(userId)).thenReturn(List.of(tx1, tx2));
        when(pocketService.listByUserId(userId)).thenReturn(List.of(pocket));

        StatementExportRequest req = StatementExportRequest.builder()
                .year(2026)
                .month(10)
                .build();

        StatementSummaryDto summary = exportService.getStatementSummary(userId, req);

        assertNotNull(summary);
        assertEquals(userId, summary.getUserId());
        assertEquals("OCTOBER 2026", summary.getPeriod());
        assertEquals(new BigDecimal("10000000.00"), summary.getTotalIncome());
        assertEquals(new BigDecimal("3000000.00"), summary.getTotalExpense());
        assertEquals(new BigDecimal("7000000.00"), summary.getNetSavings());
        assertEquals(new BigDecimal("70.00"), summary.getSavingsRate());
        assertEquals(2, summary.getTransactionCount());
        assertEquals(1, summary.getIncomeCount());
        assertEquals(1, summary.getExpenseCount());
    }

    @Test
    void exportCsv_includesUtf8BomAndHeaders() {
        Long userId = 1L;
        Transaction tx = new Transaction();
        tx.setId(99L);
        tx.setMerchantName("Bakso Solo, Spesial");
        tx.setType("EXPENSE");
        tx.setAmount(new BigDecimal("35000.00"));
        tx.setCategoryId(1L);
        tx.setPocketId(2L);
        tx.setStatus("completed");
        tx.setTransactionTime(LocalDateTime.of(2026, 10, 20, 13, 0));

        when(transactionService.listByUserId(userId)).thenReturn(List.of(tx));

        StatementExportRequest req = StatementExportRequest.builder().year(2026).month(10).build();
        byte[] csvBytes = exportService.exportCsv(userId, req);

        assertNotNull(csvBytes);
        String csvContent = new String(csvBytes, StandardCharsets.UTF_8);
        assertTrue(csvContent.startsWith("\uFEFF"), "Must start with UTF-8 BOM");
        assertTrue(csvContent.contains("Transaction ID,Date,Time,Merchant / Title"));
        assertTrue(csvContent.contains("\"Bakso Solo, Spesial\""), "Must escape commas in title");
        assertTrue(csvContent.contains("35000.00"));
    }

    @Test
    void exportAndImportMasterData_validatesBundle() {
        MasterDataExportDto exportDto = exportService.exportMasterData("superadmin");
        assertNotNull(exportDto);
        assertEquals("2.1.0", exportDto.getSchemaVersion());
        assertEquals("superadmin", exportDto.getExportedBy());
        assertFalse(exportDto.getCategories().isEmpty());

        Map<String, Object> importResult = exportService.importMasterData(exportDto);
        assertNotNull(importResult);
        assertEquals(true, importResult.get("success"));
        assertTrue((int) importResult.get("importedEntities") > 0);
    }
}
