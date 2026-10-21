package com.peggy.base.auth.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.base.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * Stores login credentials linked to a {@code User} record.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("auth_account")
public class Auth extends BaseEntity {

	private Long userId;
	private String username;
	private String passwordHash;
}
