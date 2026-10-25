package com.peggy.base.auth.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Request payload to apply a predefined industry permission profile.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class RbacPresetRequest {

	@NotNull
	private Long roleTemplateId;

	/**
	 * Preset key: "ZERO_TRUST", "LEAST_PRIVILEGE", "FULL_ADMIN", "AUDITOR", "MODERATOR", "SUPPORT".
	 */
	@NotBlank
	private String presetKey;
}
