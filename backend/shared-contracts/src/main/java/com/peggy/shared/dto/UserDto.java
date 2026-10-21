package com.peggy.shared.dto;

/**
 * User representation shared across services via Feign clients / events.
 */
public class UserDto {

	private Long id;
	private String email;
	private Boolean biometricEnabled;

	public UserDto() {
	}

	public UserDto(Long id, String email, Boolean biometricEnabled) {
		this.id = id;
		this.email = email;
		this.biometricEnabled = biometricEnabled;
	}

	public Long getId() {
		return id;
	}

	public void setId(Long id) {
		this.id = id;
	}

	public String getEmail() {
		return email;
	}

	public void setEmail(String email) {
		this.email = email;
	}

	public Boolean getBiometricEnabled() {
		return biometricEnabled;
	}

	public void setBiometricEnabled(Boolean biometricEnabled) {
		this.biometricEnabled = biometricEnabled;
	}
}

