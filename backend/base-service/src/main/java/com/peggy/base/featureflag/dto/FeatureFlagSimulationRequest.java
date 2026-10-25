package com.peggy.base.featureflag.dto;

import lombok.Data;

@Data
public class FeatureFlagSimulationRequest {
	private String userId = "usr_sim_01";
	private String clientPlatform = "ANDROID";
	private String appVersion = "1.0.0";
	private Boolean isProUser = false;
	private Boolean isInternalTester = false;
}
