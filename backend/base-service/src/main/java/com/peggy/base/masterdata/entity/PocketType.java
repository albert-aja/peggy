package com.peggy.base.masterdata.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.base.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * Lookup of pocket kinds (e.g. asset/liability/investment groupings) with display order.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("pocket_types")
public class PocketType extends BaseEntity {

	private String code;
	private Integer itemOrder;
}
