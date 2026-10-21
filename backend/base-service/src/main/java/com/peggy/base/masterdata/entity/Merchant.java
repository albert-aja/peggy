package com.peggy.base.masterdata.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.base.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * Known merchant (global or user-specific), used to auto-categorize transactions.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("merchants")
public class Merchant extends BaseEntity {

	private Long userId;
	private String name;
	private String normalizedName;
	private String iconLogo;
	private Long categoryId;
	private Long subcategoryId;
	private Boolean isVerified;
	private Integer popularityScore;
	private Long countryId;
}
