package com.peggy.base.featureflag.dto;

import lombok.Data;

@Data
public class FeatureFlagToggleRequest {
	private Boolean enabled;
	private String reason;
}
