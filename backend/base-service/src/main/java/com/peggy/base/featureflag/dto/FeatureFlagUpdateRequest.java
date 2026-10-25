package com.peggy.base.featureflag.dto;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import lombok.Data;

@Data
public class FeatureFlagUpdateRequest {

	private String name;
	private String description;
	private String category;
	private Boolean enabled;

	@Min(0)
	@Max(100)
	private Integer rolloutPercentage;

	private String targetAudience;
	private String customUserIds;
	private String minAppVersion;
	private String clientPlatforms;
	private String payloadJson;
	private Boolean isSticky;
	private String reason;
}
