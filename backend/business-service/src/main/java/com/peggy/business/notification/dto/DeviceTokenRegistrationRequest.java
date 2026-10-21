package com.peggy.business.notification.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class DeviceTokenRegistrationRequest {

	@NotBlank(message = "Token is required")
	private String token;

	private String deviceType;

	private String deviceName;
}
