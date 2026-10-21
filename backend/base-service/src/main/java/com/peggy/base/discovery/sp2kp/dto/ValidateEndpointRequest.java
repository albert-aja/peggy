package com.peggy.base.discovery.sp2kp.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.Map;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ValidateEndpointRequest {
	/**
	 * Explicit operator approval required for unverified endpoint testing.
	 */
	private boolean operatorApproved;

	/**
	 * Optional custom form-data or query parameters for the test probe.
	 */
	private Map<String, String> testParams;

	/**
	 * Notes or reason for running this validation test.
	 */
	private String reason;
}
