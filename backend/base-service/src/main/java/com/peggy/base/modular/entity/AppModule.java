package com.peggy.base.modular.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.base.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;
import java.math.BigDecimal;

/**
 * AppModule entity representing an extensible logical module in Peggy.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("app_modules")
public class AppModule extends BaseEntity {

	private String moduleKey;
	private String name;
	private String description;
	private String category;
	private Boolean isCore;
	private Boolean defaultEnabled;
	private Boolean available;
	private String targetAudience;
	private String minAppVersion;
	private String clientPlatforms;
	private String dependenciesJson;
	private BigDecimal estimatedSizeMb;
}
