package com.peggy.base.auth.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.base.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * Admin-panel operator account, distinct from regular app {@code User} accounts.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("admins")
public class Admin extends BaseEntity {

	private String username;
	private String passwordHash;
	private String role;
	private Boolean isActive;
}
