package com.peggy.base.auth.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

/**
 * Data transfer object for {@code AuthRoleTemplate} entity.
 */
@Data
public class AuthRoleTemplateDTO {

	private Long id;

	@NotBlank
	private String name;

	@NotBlank
	private String description;
}
