package com.peggy.base.auth.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Request payload to simulate and evaluate RBAC authorization against a role or operator username.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class RbacSimulationRequest {

	private Long roleTemplateId;
	private String roleName;
	private String username;
	private String capabilityCode;
	private String resource;
	private String action;
}
