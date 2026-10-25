package com.peggy.base.featureflag.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.Map;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ClientEvaluationResponse {
	private String clientPlatform;
	private String appVersion;
	private long timestamp;
	private Map<String, Boolean> flags;
	private Map<String, Map<String, Object>> configs;
}
