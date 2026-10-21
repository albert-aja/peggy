package com.peggy.base.auth.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

/**
 * Data transfer object for {@code AuthCapability} entity.
 */
@Data
public class AuthCapabilityDTO {

	private Long id;

	@NotBlank
	private String code;

	@NotBlank
	private String resource;

	@NotBlank
	private String action;

	private String description;
}
