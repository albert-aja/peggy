package com.peggy.base.masterdata.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.base.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * Sub-division of a {@code Category}, optionally scoped to a single user
 * (user-defined subcategories have a non-null {@code userId}).
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("subcategories")
public class Subcategory extends BaseEntity {

	private Long userId;
	private String name;
	private Long categoryId;
	private Boolean isEssential;
}
