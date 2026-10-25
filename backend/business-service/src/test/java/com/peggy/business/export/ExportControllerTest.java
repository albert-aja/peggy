package com.peggy.business.export;

import com.peggy.business.export.controller.ExportController;
import com.peggy.business.export.dto.MasterDataExportDto;
import com.peggy.business.export.dto.StatementExportRequest;
import com.peggy.business.export.dto.StatementSummaryDto;
import com.peggy.business.export.service.ExportService;
import com.peggy.shared.dto.BaseResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.ResponseEntity;

import java.math.BigDecimal;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class ExportControllerTest {

    @Mock
    private ExportService exportService;

    private ExportController exportController;

    @BeforeEach
    void setUp() {
        exportController = new ExportController(exportService);
    }

    @Test
    void getStatementSummary_returnsOkResponse() {
        StatementSummaryDto summary = StatementSummaryDto.builder()
                .userId(1L)
                .period("OCTOBER 2026")
                .totalIncome(new BigDecimal("5000000"))
                .build();

        when(exportService.getStatementSummary(eq(1L), any(StatementExportRequest.class))).thenReturn(summary);

        BaseResponse<StatementSummaryDto> resp = exportController.getStatementSummary(1L, 2026, 10, null, null, null, null);
        assertNotNull(resp);
        assertTrue(resp.isSuccess());
        assertEquals("OCTOBER 2026", resp.getData().getPeriod());
    }

    @Test
    void exportPdfStatement_returnsPdfResponseEntity() {
        byte[] pdfBytes = "%PDF-1.4 mock".getBytes();
        when(exportService.exportPdfStatement(eq(1L), any(StatementExportRequest.class))).thenReturn(pdfBytes);

        ResponseEntity<byte[]> resp = exportController.exportPdfStatement(1L, 2026, 10, null, null, null, null);
        assertNotNull(resp);
        assertEquals(200, resp.getStatusCode().value());
        assertTrue(resp.getHeaders().getContentDisposition().toString().contains("peggy-statement-2026-10.pdf"));
        assertArrayEquals(pdfBytes, resp.getBody());
    }

    @Test
    void exportExcelWorkbook_returnsXlsxResponseEntity() {
        byte[] xlsxBytes = "PK\u0003\u0004 mock".getBytes();
        when(exportService.exportExcelWorkbook(eq(1L), any(StatementExportRequest.class))).thenReturn(xlsxBytes);

        ResponseEntity<byte[]> resp = exportController.exportExcelWorkbook(1L, 2026, 10, null, null, null, null);
        assertNotNull(resp);
        assertEquals(200, resp.getStatusCode().value());
        assertTrue(resp.getHeaders().getContentDisposition().toString().contains("peggy-workbook-2026-10.xlsx"));
        assertArrayEquals(xlsxBytes, resp.getBody());
    }

    @Test
    void exportCsv_returnsCsvResponseEntity() {
        byte[] csvBytes = "ID,Date,Merchant\n".getBytes();
        when(exportService.exportCsv(eq(1L), any(StatementExportRequest.class))).thenReturn(csvBytes);

        ResponseEntity<byte[]> resp = exportController.exportCsv(1L, 2026, 10, null, null, null, null);
        assertNotNull(resp);
        assertEquals(200, resp.getStatusCode().value());
        assertTrue(resp.getHeaders().getContentDisposition().toString().contains("peggy-transactions-2026-10.csv"));
        assertArrayEquals(csvBytes, resp.getBody());
    }

    @Test
    void masterDataEndpoints_workProperly() {
        MasterDataExportDto dto = MasterDataExportDto.builder().schemaVersion("2.1.0").build();
        when(exportService.exportMasterData("admin")).thenReturn(dto);
        when(exportService.importMasterData(any())).thenReturn(Map.of("success", true));

        BaseResponse<MasterDataExportDto> exportResp = exportController.exportMasterData("admin");
        assertNotNull(exportResp);
        assertEquals("2.1.0", exportResp.getData().getSchemaVersion());

        BaseResponse<Map<String, Object>> importResp = exportController.importMasterData(dto);
        assertNotNull(importResp);
        assertEquals(true, importResp.getData().get("success"));
    }
}
