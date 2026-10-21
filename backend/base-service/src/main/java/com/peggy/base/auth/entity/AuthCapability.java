package com.peggy.base.auth.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.base.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * A single grantable permission, identified by a unique {@code code} and
 * described by a {@code resource}/{@code action} pair (e.g. resource=pocket, action=delete).
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("auth_capabilities")
public class AuthCapability extends BaseEntity {

	private String code;
	private String resource;
	private String action;
	private String description;
}
