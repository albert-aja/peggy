package com.peggy.base.auth.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

/**
 * Request payload to bulk assign, revoke, or set capabilities for a role template.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class RbacBulkAssignRequest {

	@NotNull
	private Long roleTemplateId;

	/**
	 * Target capability IDs. When {@code action} is "GRANT_ALL" or "REVOKE_ALL", this can be empty.
	 */
	private List<Long> capabilityIds;

	/**
	 * Action: "GRANT_ALL", "REVOKE_ALL", "SET", "RESOURCE_GRANT", "RESOURCE_REVOKE".
	 */
	@NotBlank
	private String action;

	/**
	 * Target resource domain (e.g. "reports", "users") when action is "RESOURCE_GRANT" or "RESOURCE_REVOKE".
	 */
	private String resource;
}
