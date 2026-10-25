package com.peggy.business.dataquality.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.List;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class DataQualitySummaryDTO {

	private long openCount;
	private long criticalCount;
	private long highCount;
	private long mediumCount;
	private long lowCount;
	private long infoCount;
	private long resolvedCount;
	private LocalDateTime lastCheckAt;
	private List<DataQualityIssueDTO> topIssues;
}
