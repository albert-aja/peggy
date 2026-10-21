package com.peggy.base.discovery.sp2kp.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class StartRunRequest {
	/**
	 * Override base URL for this run (optional, defaults to configured baseUrl).
	 */
	private String customBaseUrl;

	/**
	 * Whether to generate candidates during this run (disabled by default).
	 */
	private boolean runCandidateGeneration;

	/**
	 * Notes or label for this run.
	 */
	private String notes;
}
