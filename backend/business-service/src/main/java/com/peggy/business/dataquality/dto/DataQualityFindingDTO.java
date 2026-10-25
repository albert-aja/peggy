package com.peggy.business.dataquality.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Transient finding emitted by a DataQualityChecker prior to registry deduplication.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class DataQualityFindingDTO {

	private String issueCode;
	private String severity;
	private String scopeType;
	private Long scopeId;
	private Long userId;
	private String resourceType;
	private String resourceId;
	private String deduplicationKey;
	private String title;
	private String description;
	private String details;
}
