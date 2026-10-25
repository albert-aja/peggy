package com.peggy.base.featureflag.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class FeatureFlagDTO {
	private Long id;
	private String key;
	private String name;
	private String description;
	private String category;
	private Boolean enabled;
	private Integer rolloutPercentage;
	private String targetAudience;
	private String customUserIds;
	private String minAppVersion;
	private String clientPlatforms;
	private String payloadJson;
	private Boolean isSticky;
	private LocalDateTime createTime;
	private LocalDateTime updateTime;
}
