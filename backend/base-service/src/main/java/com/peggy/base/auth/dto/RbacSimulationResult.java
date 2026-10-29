package com.peggy.base.auth.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Output evaluation result of an RBAC simulation probe.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class RbacSimulationResult {

	private boolean permitted;
	private String roleName;
	private Long roleTemplateId;
	private String username;
	private String evaluatedCode;
	private String reason;
	private AuthCapabilityDTO matchedCapability;
	private String evaluationTimestamp;

	/**
	 * Set to true if the permission was granted via an active temporal ephemeral grant or delegated role.
	 */
	private boolean grantedViaEphemeral;

	/**
	 * Active ephemeral grant info if applicable.
	 */
	private AuthEphemeralGrantDTO activeEphemeralGrant;
}
