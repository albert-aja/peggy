package com.peggy.business.export.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class MasterDataExportDto {
    private String schemaVersion;
    private LocalDateTime exportedAt;
    private String exportedBy;
    private List<Map<String, Object>> categories;
    private List<Map<String, Object>> subcategories;
    private List<Map<String, Object>> institutions;
    private List<Map<String, Object>> currencies;
    private List<Map<String, Object>> pocketTypes;
    private Map<String, Integer> entityCounts;
}
