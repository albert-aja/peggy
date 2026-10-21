package com.peggy.base.masterdata.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.base.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * ISO currency reference data (name, code, symbol, decimal precision).
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("currencies")
public class Currency extends BaseEntity {

	private String name;
	private String code;
	private String symbol;
	private Integer decimalPlaces;
}
