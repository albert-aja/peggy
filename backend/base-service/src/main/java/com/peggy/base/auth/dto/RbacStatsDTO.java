package com.peggy.base.auth.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Metric summary of the Granular RBAC Permissions Matrix.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class RbacStatsDTO {

	private int totalRoles;
	private int totalCapabilities;
	private int totalGrants;
	private int totalResources;
	private double averageGrantsPerRole;
	private double leastPrivilegeIndex;
}
