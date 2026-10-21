package com.peggy.base.discovery.sp2kp.dto;

import com.peggy.base.discovery.sp2kp.enums.ConfidenceLevel;
import com.peggy.base.discovery.sp2kp.enums.DiscoverySource;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.ArrayList;
import java.util.List;

/**
 * Candidate endpoint extracted from static JS analysis, HAR import, or generator.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class DiscoveredCandidate {
	private String host;
	private String path;
	private String httpMethod;
	private String sourceUrl;
	private String codeSnippet;
	private DiscoverySource discoverySource;
	private ConfidenceLevel confidence;
	private String requestContentType;

	@Builder.Default
	private List<String> requestFields = new ArrayList<>();

	@Builder.Default
	private List<String> queryParameters = new ArrayList<>();

	private Integer httpStatus;
	private String responseContentType;
	private String responseBodySummary;
	private Long responseSizeBytes;
	private String evidenceSummary;
}
