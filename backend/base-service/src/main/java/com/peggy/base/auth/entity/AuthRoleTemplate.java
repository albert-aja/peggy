package com.peggy.base.auth.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.base.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * A named, reusable bundle of {@code AuthCapability} grants (e.g. "pocket_owner").
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("auth_role_templates")
public class AuthRoleTemplate extends BaseEntity {

	private String name;
	private String description;
}
