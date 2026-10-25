package com.peggy.base.auth.dto;

import jakarta.validation.constraints.NotNull;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Request payload to atomically toggle a capability grant for a role template.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class RbacToggleRequest {

	@NotNull
	private Long roleTemplateId;

	@NotNull
	private Long capabilityId;

	/**
	 * Desired grant status. If {@code null}, flips the current state.
	 */
	private Boolean granted;
}
