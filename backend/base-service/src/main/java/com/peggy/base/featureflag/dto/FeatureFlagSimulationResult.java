package com.peggy.base.featureflag.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;
import java.util.Map;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class FeatureFlagSimulationResult {

	private String userId;
	private String clientPlatform;
	private String appVersion;
	private int totalFlagsEvaluated;
	private int enabledFlagsCount;
	private int disabledFlagsCount;
	private List<FlagEvaluationDetail> evaluations;

	@Data
	@Builder
	@NoArgsConstructor
	@AllArgsConstructor
	public static class FlagEvaluationDetail {
		private String flagKey;
		private String flagName;
		private String category;
		private boolean enabled;
		private int rolloutPercentage;
		private int calculatedCohortBucket;
		private boolean withinRolloutBucket;
		private String decisionReason;
		private Map<String, Object> payload;
	}
}
