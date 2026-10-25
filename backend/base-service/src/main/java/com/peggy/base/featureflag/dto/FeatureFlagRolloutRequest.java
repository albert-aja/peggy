package com.peggy.base.featureflag.dto;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

@Data
public class FeatureFlagRolloutRequest {

	@NotNull
	@Min(0)
	@Max(100)
	private Integer rolloutPercentage;

	private String reason;
}
