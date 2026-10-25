package com.peggy.business.export.controller;

import com.peggy.business.export.dto.MasterDataExportDto;
import com.peggy.business.export.dto.StatementExportRequest;
import com.peggy.business.export.dto.StatementSummaryDto;
import com.peggy.business.export.service.ExportService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;
import java.util.Map;

@RestController
@RequestMapping("/api/export")
@RequiredArgsConstructor
public class ExportController {

    private final ExportService exportService;

    @GetMapping("/statement/summary")
    public BaseResponse<StatementSummaryDto> getStatementSummary(
            @RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId,
            @RequestParam(required = false) Integer year,
            @RequestParam(required = false) Integer month,
            @RequestParam(required = false) Long pocketId,
            @RequestParam(required = false) String type,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate) {

        StatementExportRequest req = StatementExportRequest.builder()
                .year(year)
                .month(month)
                .pocketId(pocketId)
                .type(type)
                .startDate(startDate)
                .endDate(endDate)
                .build();

        return BaseResponse.ok(exportService.getStatementSummary(userId, req));
    }

    @GetMapping("/statement/pdf")
    public ResponseEntity<byte[]> exportPdfStatement(
            @RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId,
            @RequestParam(required = false) Integer year,
            @RequestParam(required = false) Integer month,
            @RequestParam(required = false) Long pocketId,
            @RequestParam(required = false) String type,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate) {

        StatementExportRequest req = StatementExportRequest.builder()
                .year(year)
                .month(month)
                .pocketId(pocketId)
                .type(type)
                .startDate(startDate)
                .endDate(endDate)
                .build();

        byte[] pdfBytes = exportService.exportPdfStatement(userId, req);
        String filename = String.format("peggy-statement-%d-%02d.pdf",
                year != null ? year : 2026,
                month != null ? month : 10);

        return ResponseEntity.ok()
                .header(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename=\"" + filename + "\"")
                .contentType(MediaType.APPLICATION_PDF)
                .contentLength(pdfBytes.length)
                .body(pdfBytes);
    }

    @GetMapping("/statement/excel")
    public ResponseEntity<byte[]> exportExcelWorkbook(
            @RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId,
            @RequestParam(required = false) Integer year,
            @RequestParam(required = false) Integer month,
            @RequestParam(required = false) Long pocketId,
            @RequestParam(required = false) String type,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate) {

        StatementExportRequest req = StatementExportRequest.builder()
                .year(year)
                .month(month)
                .pocketId(pocketId)
                .type(type)
                .startDate(startDate)
                .endDate(endDate)
                .build();

        byte[] excelBytes = exportService.exportExcelWorkbook(userId, req);
        String filename = String.format("peggy-workbook-%d-%02d.xlsx",
                year != null ? year : 2026,
                month != null ? month : 10);

        return ResponseEntity.ok()
                .header(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename=\"" + filename + "\"")
                .contentType(MediaType.parseMediaType("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"))
                .contentLength(excelBytes.length)
                .body(excelBytes);
    }

    @GetMapping("/statement/csv")
    public ResponseEntity<byte[]> exportCsv(
            @RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId,
            @RequestParam(required = false) Integer year,
            @RequestParam(required = false) Integer month,
            @RequestParam(required = false) Long pocketId,
            @RequestParam(required = false) String type,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate) {

        StatementExportRequest req = StatementExportRequest.builder()
                .year(year)
                .month(month)
                .pocketId(pocketId)
                .type(type)
                .startDate(startDate)
                .endDate(endDate)
                .build();

        byte[] csvBytes = exportService.exportCsv(userId, req);
        String filename = String.format("peggy-transactions-%d-%02d.csv",
                year != null ? year : 2026,
                month != null ? month : 10);

        return ResponseEntity.ok()
                .header(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename=\"" + filename + "\"")
                .contentType(MediaType.parseMediaType("text/csv; charset=UTF-8"))
                .contentLength(csvBytes.length)
                .body(csvBytes);
    }

    @GetMapping("/admin/master-data")
    public BaseResponse<MasterDataExportDto> exportMasterData(
            @RequestHeader(value = "X-Admin-User", defaultValue = "admin") String adminUser) {
        return BaseResponse.ok(exportService.exportMasterData(adminUser));
    }

    @PostMapping("/admin/master-data/import")
    public BaseResponse<Map<String, Object>> importMasterData(
            @RequestBody MasterDataExportDto bundle) {
        return BaseResponse.ok(exportService.importMasterData(bundle));
    }
}
