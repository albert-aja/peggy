package com.peggy.base.auth.dto;

import lombok.Data;

/**
 * Data transfer object for {@code Auth} entity.
 */
@Data
public class AuthDTO {

	private Long id;
	private Long userId;
	private String username;
}
