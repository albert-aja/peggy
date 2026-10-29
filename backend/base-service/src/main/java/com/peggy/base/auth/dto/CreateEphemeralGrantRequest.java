package com.peggy.base.auth.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class CreateEphemeralGrantRequest implements Serializable {

	/**
	 * Either "CAPABILITY" or "ROLE_DELEGATION"
	 */
	@NotBlank(message = "grantType is required ('CAPABILITY' or 'ROLE_DELEGATION')")
	private String grantType;

	/**
	 * Target user or operator receiving the elevated grant
	 */
	@NotBlank(message = "granteeUsername is required")
	private String granteeUsername;

	/**
	 * Capability ID (optional if capabilityCode provided)
	 */
	private Long capabilityId;

	/**
	 * Capability code (optional if capabilityId provided)
	 */
	private String capabilityCode;

	/**
	 * Role template ID (optional if roleName provided)
	 */
	private Long roleTemplateId;

	/**
	 * Role template name (optional if roleTemplateId provided)
	 */
	private String roleName;

	/**
	 * Time-to-live in seconds (must be positive, e.g. 7200 for 2 hours)
	 */
	@NotNull(message = "ttlSeconds is required")
	@Positive(message = "ttlSeconds must be strictly greater than 0")
	private Long ttlSeconds;

	/**
	 * Required business justification (e.g. "External audit window")
	 */
	@NotBlank(message = "justification is required")
	private String justification;

	/**
	 * Operator performing the grant. Defaults to "admin" if empty.
	 */
	private String grantedBy;
}
