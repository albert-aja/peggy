package com.peggy.base.masterdata.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.base.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * Country reference data, linked to its default {@code Currency}.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("countries")
public class Country extends BaseEntity {

	private String iso2Code;
	private String iso3Code;
	private String name;
	private Long currencyId;
}
