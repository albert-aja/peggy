package com.peggy.base.auth.dto;

import jakarta.validation.constraints.NotNull;
import lombok.Data;

/**
 * Data transfer object for {@code AuthRoleTemplateCapability} entity.
 */
@Data
public class AuthRoleTemplateCapabilityDTO {

	private Long id;

	@NotNull
	private Long roleTemplateId;

	@NotNull
	private Long capabilityId;
}
