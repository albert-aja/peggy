package com.peggy.base.auth.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Composite representation of all role templates, granular capabilities,
 * and current active permission matrix grants.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class RbacMatrixDTO {

	private List<AuthRoleTemplateDTO> roles;
	private List<AuthCapabilityDTO> capabilities;
	private Map<Long, Set<Long>> grantsByRoleId;
	private List<AuthRoleTemplateCapabilityDTO> rawGrants;
	private RbacStatsDTO stats;
}
