package com.peggy.business.export.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDate;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class StatementExportRequest {
    private LocalDate startDate;
    private LocalDate endDate;
    private Integer year;
    private Integer month;
    private Long pocketId;
    private String type; // ALL, INCOME, EXPENSE
    private String format; // PDF, EXCEL, CSV
    private Boolean includeVoided;
    private String timezone;
}
