package com.peggy.business.dataquality.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class DataQualityCheckRunDTO {

	private Long id;
	private String checkCode;
	private String scopeType;
	private Long scopeId;
	private String status;
	private LocalDateTime startedAt;
	private LocalDateTime finishedAt;
	private Integer findingsCount;
	private String errorSummary;
	private String triggeredBy;
	private Long durationMs;
}
