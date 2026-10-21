package com.peggy.base.auth.dto;

import lombok.Data;

/**
 * Data transfer object for {@code Admin} entity.
 */
@Data
public class AdminDTO {

	private Long id;
	private String username;
	private String role;
	private Boolean isActive;
}
