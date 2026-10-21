package com.peggy.base.auth.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.base.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * Join entity granting a single {@code AuthCapability} to an {@code AuthRoleTemplate}.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("auth_role_template_capabilities")
public class AuthRoleTemplateCapability extends BaseEntity {

	private Long roleTemplateId;
	private Long capabilityId;
}
