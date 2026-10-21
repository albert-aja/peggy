package com.peggy.business.pocketcollab.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * Custom role defined for collaborators on a pocket.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("pocket_roles")
public class PocketRole extends BaseEntity {

	private Long pocketId;
	private String name;
	private Long templateId;
}
