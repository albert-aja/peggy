package com.peggy.base.auth.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.Data;

/**
 * Mobile-app registration request: creates a {@code User} profile plus its
 * linked {@code Auth} login credentials in one call.
 */
@Data
public class RegisterRequest {

	@NotBlank
	private String username;

	@NotBlank
	@Email
	private String email;

	@NotBlank
	@Size(min = 8)
	private String password;
}
