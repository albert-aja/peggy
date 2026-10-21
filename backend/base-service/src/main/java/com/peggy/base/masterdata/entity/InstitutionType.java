package com.peggy.base.masterdata.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.base.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * Grouping/category of {@code Institution} records, with display order.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("institution_types")
public class InstitutionType extends BaseEntity {

	private String name;
	private Integer itemOrder;
}
