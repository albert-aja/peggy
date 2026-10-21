package com.peggy.business.rule.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * User-configured rule definition for automated actions or categorization.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("rules")
public class Rule extends BaseEntity {

	private Long userId;
	private String name;
	private Boolean isActive;
}
