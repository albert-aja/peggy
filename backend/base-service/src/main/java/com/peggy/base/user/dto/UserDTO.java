package com.peggy.base.user.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import lombok.Data;

import java.time.LocalDateTime;

/**
 * Data transfer object for {@code User} entity. Deliberately excludes
 * {@code pinHash} - never exposed via the API; change it through the
 * dedicated PIN endpoint instead.
 */
@Data
public class UserDTO {

	private Long id;

	@NotBlank
	@Email
	private String email;

	private Boolean biometricEnabled;
	private LocalDateTime lastLoginAt;
}
