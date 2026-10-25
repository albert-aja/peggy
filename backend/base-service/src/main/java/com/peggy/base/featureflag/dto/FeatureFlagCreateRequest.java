package com.peggy.base.featureflag.dto;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import lombok.Data;

@Data
public class FeatureFlagCreateRequest {

	@NotBlank(message = "Flag key is required")
	private String key;

	@NotBlank(message = "Flag name is required")
	private String name;

	private String description;

	private String category = "CORE_LEDGER";

	private Boolean enabled = true;

	@Min(0)
	@Max(100)
	private Integer rolloutPercentage = 100;

	private String targetAudience = "ALL";

	private String customUserIds;

	private String minAppVersion = "1.0.0";

	private String clientPlatforms = "ALL";

	private String payloadJson = "{}";

	private Boolean isSticky = true;
}
