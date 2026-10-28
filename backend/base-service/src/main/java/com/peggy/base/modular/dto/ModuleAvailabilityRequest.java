package com.peggy.base.modular.dto;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class ModuleAvailabilityRequest {
	private Boolean available;
	private String targetAudience;
	private String minAppVersion;
}
