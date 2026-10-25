package com.peggy.base.featureflag.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.base.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * Feature Flag & Remote Config model.
 * Controls master gating, percentage rollouts, target cohorts, and dynamic JSON configurations.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("feature_flags")
public class FeatureFlag extends BaseEntity {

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
}
